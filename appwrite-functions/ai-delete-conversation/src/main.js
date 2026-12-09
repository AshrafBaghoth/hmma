'use strict';

const appwrite = require('./appwrite');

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

module.exports = async ({ req, res, log, error }) => {
  const userId = header(req, 'x-appwrite-user-id');
  if (!userId) return fail(res, 'Please sign in.', 401, 'unauthorized');

  const body = parseBody(req);
  if (!body) return fail(res, 'Invalid request body.', 400, 'invalid_body');
  const conversationId =
    typeof body.conversationId === 'string' ? body.conversationId : '';
  if (!conversationId) {
    return fail(res, 'Conversation is required.', 400, 'invalid_body');
  }

  try {
    const conversation = await appwrite
      .getRow('ai_conversations', conversationId)
      .catch(() => null);
    if (!conversation || conversation.data?.user_id !== userId) {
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
};
