'use strict';

const { systemPromptFor } = require('./prompts');
const gemini = require('./gemini');
const appwrite = require('./appwrite');

const MAX_MESSAGE_CHARS = Number(process.env.MAX_MESSAGE_CHARS || 8000);
const MAX_HISTORY_MESSAGES = Number(process.env.MAX_HISTORY_MESSAGES || 12);
const MAX_ATTACHMENTS = Number(process.env.MAX_ATTACHMENTS || 4);
const MAX_ATTACHMENT_BYTES = Number(process.env.MAX_ATTACHMENT_BYTES || 8 * 1024 * 1024);
const DAILY_LIMIT = Number(process.env.AI_DAILY_MESSAGE_LIMIT || 100);

const TEXT_TYPES = ['text/plain', 'text/csv', 'text/markdown', 'application/json'];
const INLINE_TYPES = ['image/png', 'image/jpeg', 'image/webp', 'application/pdf'];
const ALLOWED_EXTENSIONS = ['txt', 'csv', 'json', 'md', 'pdf', 'png', 'jpg', 'jpeg', 'webp'];

function header(req, name) {
  const headers = req.headers || {};
  return headers[name] || headers[name.toLowerCase()] || '';
}

function json(res, payload, status = 200) {
  return res.json(payload, status);
}

function fail(res, message, status, code) {
  return json(res, { error: message, code }, status);
}

function parseBody(req) {
  if (!req.body) return {};
  if (typeof req.body === 'object') return req.body;
  try {
    return JSON.parse(req.body);
  } catch {
    return null;
  }
}

function extensionOf(name) {
  const clean = String(name || '').split(/[/\\]/).pop() || '';
  const index = clean.lastIndexOf('.');
  if (index < 0 || index === clean.length - 1) return '';
  return clean.slice(index + 1).toLowerCase();
}

async function loadHistory(conversationId, message) {
  const list = await appwrite.listRows('ai_messages', [
    { method: 'equal', attribute: 'conversation_id', values: [conversationId] },
    { method: 'orderDesc', attribute: 'created_at' },
    { method: 'limit', values: [MAX_HISTORY_MESSAGES + 2] },
  ]);
  const rows = (list.rows || []).slice().reverse();
  const history = [];
  for (const row of rows) {
    const data = row.data || {};
    const role = data.role;
    const content = typeof data.content === 'string' ? data.content : '';
    if ((role !== 'user' && role !== 'assistant') || !content.trim()) continue;
    history.push({
      role,
      content: content.slice(0, MAX_MESSAGE_CHARS),
    });
  }
  const last = history[history.length - 1];
  if (last && last.role === 'user' && last.content.trim() === message.trim()) {
    history.pop();
  }
  return history.slice(-MAX_HISTORY_MESSAGES);
}

async function checkQuota(userId) {
  const since = new Date(Date.now() - 24 * 60 * 60 * 1000).toISOString();
  const list = await appwrite.listRows('ai_usage', [
    { method: 'equal', attribute: 'user_id', values: [userId] },
    { method: 'greaterThanEqual', attribute: 'created_at', values: [since] },
    { method: 'limit', values: [1] },
  ]);
  return (list.total || 0) < DAILY_LIMIT;
}

async function reserveUsage(userId, conversationId) {
  const now = new Date().toISOString();
  return appwrite.createRow(
    'ai_usage',
    {
      user_id: userId,
      conversation_id: conversationId,
      model: process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite',
      input_tokens: 0,
      output_tokens: 0,
      estimated_cost: 0,
      status: 'pending',
      created_at: now,
    },
    [
      `read("user:${userId}")`,
      `update("user:${userId}")`,
      `delete("user:${userId}")`,
    ],
  );
}

async function completeUsage(usageId, result) {
  try {
    await appwrite.updateRow('ai_usage', usageId, {
      model: result.model,
      input_tokens: result.inputTokens,
      output_tokens: result.outputTokens,
      status: 'completed',
    });
  } catch {
    // The pending row still counts towards the quota (fail closed).
  }
}

async function failUsage(usageId) {
  try {
    await appwrite.updateRow('ai_usage', usageId, {
      status: 'failed',
    });
  } catch {
    // The pending row still counts towards the quota (fail closed).
  }
}

async function loadTaskContext(taskId, userId) {
  try {
    const task = await appwrite.getRow('tasks', taskId);
    const data = task.data || {};
    const isAssigned = data.assigned_talent_id === userId;
    const isOwner = data.business_user_id === userId;
    if (!isAssigned && !isOwner) return { allowed: false };
    return {
      allowed: true,
      text: [
        `Current task title: ${data.title || 'Untitled'}`,
        `Category: ${data.category || 'unspecified'}`,
        `Budget type: ${data.budget_type || 'unspecified'}`,
        `Deadline: ${data.deadline || 'not specified'}`,
        `Task description:\n${(data.description || '').slice(0, 4000)}`,
      ].join('\n'),
    };
  } catch {
    return { allowed: false };
  }
}

async function loadAttachments(fileIds, userId) {
  const attachments = [];
  for (const fileId of fileIds.slice(0, MAX_ATTACHMENTS)) {
    if (typeof fileId !== 'string' || !fileId) continue;
    const meta = await appwrite.getFileMeta(fileId);
    if (!appwrite.canRead(meta.permissions || [], userId)) {
      const error = new Error('You do not have access to one of these attachments.');
      error.status = 403;
      throw error;
    }
    const extension = extensionOf(meta.name || '');
    if (!ALLOWED_EXTENSIONS.includes(extension)) {
      const error = new Error('Unsupported attachment type.');
      error.status = 415;
      throw error;
    }
    if ((meta.sizeOriginal || 0) > MAX_ATTACHMENT_BYTES) {
      const error = new Error('One of the attachments is too large.');
      error.status = 413;
      throw error;
    }
    const mimeType = meta.mimeType || 'application/octet-stream';
    if (!TEXT_TYPES.includes(mimeType) && !INLINE_TYPES.includes(mimeType)) {
      const error = new Error(`Unsupported attachment type: ${mimeType}.`);
      error.status = 415;
      throw error;
    }
    const bytes = await appwrite.downloadFile(fileId);
    if (bytes.length > MAX_ATTACHMENT_BYTES) {
      const error = new Error('One of the attachments is too large.');
      error.status = 413;
      throw error;
    }
    if (TEXT_TYPES.includes(mimeType)) {
      attachments.push({
        name: meta.name || fileId,
        text: bytes.toString('utf8').slice(0, MAX_MESSAGE_CHARS),
      });
    } else {
      attachments.push({
        name: meta.name || fileId,
        inlineData: { mimeType, data: bytes.toString('base64') },
      });
    }
  }
  return attachments;
}

function codeForStatus(status) {
  return (
    {
      401: 'unauthorized',
      403: 'task_not_authorized',
      404: 'conversation_not_found',
      413: 'file_too_large',
      415: 'unsupported_file',
      429: 'quota_exceeded',
      504: 'ai_timeout',
    }[status] || 'ai_unavailable'
  );
}

module.exports = async ({ req, res, log, error }) => {
  appwrite.configure({ apiKey: header(req, 'x-appwrite-key') });
  const userId = header(req, 'x-appwrite-user-id');
  if (!userId) {
    return fail(res, 'Please sign in to use the AI assistant.', 401, 'unauthorized');
  }

  const body = parseBody(req);
  if (!body) return fail(res, 'Invalid request body.', 400, 'invalid_body');

  const conversationId =
    typeof body.conversationId === 'string' ? body.conversationId : '';
  const message = typeof body.message === 'string' ? body.message.trim() : '';
  const assistantType =
    typeof body.assistantType === 'string' ? body.assistantType : 'general';
  const requestTaskId =
    typeof body.taskId === 'string' && body.taskId ? body.taskId : null;
  const fileIds = Array.isArray(body.attachmentFileIds)
    ? body.attachmentFileIds
    : [];

  if (!conversationId) {
    return fail(res, 'Conversation is required.', 400, 'invalid_body');
  }
  if (!message) return fail(res, 'Message is required.', 400, 'invalid_body');
  if (message.length > MAX_MESSAGE_CHARS) {
    return fail(res, 'Your message is too long.', 413, 'message_too_long');
  }
  if (fileIds.length > MAX_ATTACHMENTS) {
    return fail(res, 'Too many attachments.', 413, 'too_many_attachments');
  }

  let usageId = null;
  try {
    const conversation = await appwrite
      .getRow('ai_conversations', conversationId)
      .catch(() => null);
    if (!conversation || conversation.data?.user_id !== userId) {
      return fail(res, 'Conversation not found.', 404, 'conversation_not_found');
    }

    const conversationTaskId = conversation.data?.task_id || null;
    if (requestTaskId && conversationTaskId !== requestTaskId) {
      return fail(
        res,
        'This conversation belongs to a different task.',
        403,
        'task_not_authorized',
      );
    }
    const taskId = conversationTaskId;

    let taskContext = '';
    if (taskId) {
      const task = await loadTaskContext(taskId, userId);
      if (!task.allowed) {
        return fail(
          res,
          'You are not authorized to use AI for this task.',
          403,
          'task_not_authorized',
        );
      }
      taskContext = `\n\nAuthorized task context:\n${task.text}`;
    }

    const allowed = await checkQuota(userId);
    if (!allowed) {
      return fail(
        res,
        'Daily AI usage limit reached. Please try again tomorrow.',
        429,
        'quota_exceeded',
      );
    }

    const attachments = await loadAttachments(fileIds, userId);
    const history = await loadHistory(conversationId, message);
    const usage = await reserveUsage(userId, conversationId);
    usageId = usage.$id;

    const result = await gemini.generate({
      systemPrompt: systemPromptFor(assistantType) + taskContext,
      history,
      message,
      attachments,
    });

    await completeUsage(usageId, result);
    await appwrite
      .updateRow('ai_conversations', conversationId, {
        updated_at: new Date().toISOString(),
      })
      .catch(() => undefined);

    return json(res, { content: result.content, model: result.model });
  } catch (err) {
    if (usageId) await failUsage(usageId);
    error(err.providerMessage || err.message);
    const status = err.status || 500;
    const message =
      status === 429
        ? 'AI usage limit reached. Please try again later.'
        : status === 504
          ? 'The AI service timed out. Please try again.'
          : status === 413
            ? 'One of the attachments is too large.'
            : status === 415
              ? 'One of the attachments is not supported.'
              : status === 403
                ? 'You do not have access to one of the attachments.'
                : 'The AI service could not complete this request.';
    return fail(res, message, status, codeForStatus(status));
  }
};
