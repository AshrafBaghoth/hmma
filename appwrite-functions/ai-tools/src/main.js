'use strict';

const appwrite = require('./appwrite');
const marketplace = require('./marketplace');

const MAX_FILE_BYTES = Number(process.env.MAX_GENERATED_FILE_BYTES || 2 * 1024 * 1024);
const FORMATS = {
  csv: { mimeType: 'text/csv', extension: 'csv' },
  txt: { mimeType: 'text/plain', extension: 'txt' },
  md: { mimeType: 'text/markdown', extension: 'md' },
  json: { mimeType: 'application/json', extension: 'json' },
};

const MARKETPLACE_ACTIONS = new Set([
  'proposal.submit',
  'proposal.withdraw',
  'proposal.accept',
  'proposal.reject',
  'conversation.create',
  'message.send',
  'delivery.submit',
  'delivery.review',
]);

function header(req, name) {
  const headers = req.headers || {};
  return headers[name] || headers[name.toLowerCase()] || '';
}

function fail(res, message, status, code) {
  return res.json({ error: message, code }, status);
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

function fileReadyContent(content, format) {
  if (format !== 'csv' && format !== 'json') return content;
  const match = content.match(/```(?:csv|json)?\s*\n([\s\S]*?)```/i);
  return match ? match[1].trim() : content;
}

function sanitizeFileName(value, extension) {
  const base = String(value || '')
    .split(/[/\\]/)
    .pop()
    .replace(/[^\w.\- ]/g, '_')
    .trim();
  let name = base || `aden_file.${extension}`;
  if (!name.toLowerCase().endsWith(`.${extension}`)) {
    const dot = name.lastIndexOf('.');
    name = `${dot > 0 ? name.slice(0, dot) : name}.${extension}`;
  }
  if (name.length > 120) {
    name = `${name.slice(0, 120 - extension.length - 1)}.${extension}`;
  }
  return name;
}

async function ownedConversation(conversationId, userId) {
  const conversation = await appwrite
    .getRow('ai_conversations', conversationId)
    .catch(() => null);
  if (!conversation || conversation.data?.user_id !== userId) return null;
  return conversation;
}

async function generateFile(body, userId, res, log, error) {
  const conversationId =
    typeof body.conversationId === 'string' ? body.conversationId : '';
  const content = typeof body.content === 'string' ? body.content : '';
  const format = typeof body.format === 'string' ? body.format : 'txt';
  const definition = FORMATS[format];

  if (!conversationId) {
    return fail(res, 'Conversation is required.', 400, 'invalid_body');
  }
  if (!content.trim()) {
    return fail(res, 'Content is required.', 400, 'invalid_body');
  }
  if (!definition) {
    return fail(res, 'Unsupported file format.', 415, 'unsupported_file');
  }
  if (Buffer.byteLength(content, 'utf8') > MAX_FILE_BYTES) {
    return fail(res, 'Generated file is too large.', 413, 'file_too_large');
  }

  try {
    const conversation = await ownedConversation(conversationId, userId);
    if (!conversation) {
      return fail(res, 'Conversation not found.', 404, 'conversation_not_found');
    }

    const fileName = sanitizeFileName(body.fileName, definition.extension);
    const bytes = Buffer.from(
      fileReadyContent(content, definition.extension),
      'utf8',
    );
    const stored = await appwrite.uploadFile({
      bytes,
      fileName,
      mimeType: definition.mimeType,
      permissions: [
        `read("user:${userId}")`,
        `update("user:${userId}")`,
        `delete("user:${userId}")`,
      ],
    });

    const row = await appwrite.createRow(
      'ai_generated_files',
      {
        user_id: userId,
        conversation_id: conversationId,
        task_id: conversation.data?.task_id || null,
        file_id: stored.$id,
        file_name: fileName,
        file_type: definition.extension,
        created_at: new Date().toISOString(),
      },
      [
        `read("user:${userId}")`,
        `update("user:${userId}")`,
        `delete("user:${userId}")`,
      ],
    );

    return res.json({
      file: {
        $id: row.$id,
        user_id: userId,
        conversation_id: conversationId,
        task_id: conversation.data?.task_id || null,
        file_id: stored.$id,
        file_name: fileName,
        file_type: definition.extension,
        created_at: row.data?.created_at,
      },
    });
  } catch (err) {
    error(err.message);
    return fail(res, 'Could not generate the file.', err.status || 500, 'ai_unavailable');
  }
}

async function deleteConversation(body, userId, res, log, error) {
  const conversationId =
    typeof body.conversationId === 'string' ? body.conversationId : '';
  if (!conversationId) {
    return fail(res, 'Conversation is required.', 400, 'invalid_body');
  }

  try {
    const conversation = await ownedConversation(conversationId, userId);
    if (!conversation) {
      return fail(res, 'Conversation not found.', 404, 'conversation_not_found');
    }

    let deletedAttachments = 0;
    const messages = await appwrite.listAllRows('ai_messages', [
      { method: 'equal', attribute: 'conversation_id', values: [conversationId] },
    ]);
    for (const message of messages) {
      const fileIds = Array.isArray(message.data?.attachment_file_ids)
        ? message.data.attachment_file_ids
        : [];
      for (const fileId of fileIds) {
        try {
          await appwrite.deleteFile(fileId);
          deletedAttachments += 1;
        } catch (fileError) {
          log(`Could not delete attachment ${fileId}: ${fileError.message}`);
        }
      }
      await appwrite.deleteRow('ai_messages', message.$id);
    }

    let deletedFiles = 0;
    const generated = await appwrite.listAllRows('ai_generated_files', [
      { method: 'equal', attribute: 'conversation_id', values: [conversationId] },
    ]);
    for (const row of generated) {
      const fileId = row.data?.file_id;
      if (fileId) {
        try {
          await appwrite.deleteFile(fileId);
          deletedFiles += 1;
        } catch (fileError) {
          log(`Could not delete generated file ${fileId}: ${fileError.message}`);
        }
      }
      await appwrite.deleteRow('ai_generated_files', row.$id);
    }

    await appwrite.deleteRow('ai_conversations', conversationId);
    return res.json({
      deleted: {
        messages: messages.length,
        attachments: deletedAttachments,
        generatedFiles: deletedFiles,
      },
    });
  } catch (err) {
    error(err.message);
    return fail(res, 'Could not delete the conversation.', err.status || 500, 'ai_unavailable');
  }
}

module.exports = async ({ req, res, log, error }) => {
  appwrite.configure({ apiKey: header(req, 'x-appwrite-key') });
  const userId = header(req, 'x-appwrite-user-id');
  if (!userId) return fail(res, 'Please sign in.', 401, 'unauthorized');

  const body = parseBody(req);
  if (!body) return fail(res, 'Invalid request body.', 400, 'invalid_body');

  const action = typeof body.action === 'string' ? body.action : '';
  if (MARKETPLACE_ACTIONS.has(action)) {
    return marketplace({ req, res, log, error });
  }
  if (action === 'generateFile') return generateFile(body, userId, res, log, error);
  if (action === 'deleteConversation') {
    return deleteConversation(body, userId, res, log, error);
  }
  return fail(res, 'Unsupported action.', 400, 'invalid_action');
};
