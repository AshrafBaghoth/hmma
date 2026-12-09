'use strict';

const appwrite = require('./appwrite');

const PROFILES = 'profiles';
const TASKS = 'tasks';
const PROPOSALS = 'proposals';
const CONVERSATIONS = 'conversations';
const PARTICIPANTS = 'conversation_participants';
const MESSAGES = 'messages';
const DELIVERIES = 'deliveries';

const MIN_PROPOSAL_CHARS = 10;
const MIN_DELIVERY_CHARS = 10;

function header(req, name) {
  const headers = req.headers || {};
  return headers[name] || headers[name.toLowerCase()] || '';
}

function json(res, payload, status = 200) {
  return res.json(payload, status);
}

function fail(res, message, status = 400, code) {
  return json(res, { error: message, code }, status);
}

function parseBody(req) {
  if (!req.body) return {};
  if (typeof req.body === 'object') return req.body;
  try {
    const parsed = JSON.parse(req.body);
    return parsed && typeof parsed === 'object' ? parsed : null;
  } catch {
    return null;
  }
}

function now() {
  return new Date().toISOString();
}

function str(value) {
  return typeof value === 'string' ? value.trim() : '';
}

function num(value) {
  const parsed = Number(value);
  return Number.isFinite(parsed) ? parsed : null;
}

function readPermission(userId) {
  return `read("user:${userId}")`;
}

function mutationPermission(kind, userId) {
  return `${kind}("user:${userId}")`;
}

function readPermissions(userIds) {
  return [...new Set(userIds.filter((id) => typeof id === 'string' && id))].map(
    readPermission,
  );
}

async function getRowOrNull(tableId, rowId) {
  try {
    return await appwrite.getRow(tableId, rowId);
  } catch (error) {
    if (error.status === 404) return null;
    throw error;
  }
}

async function getRowOrThrow(tableId, rowId, label) {
  if (!rowId) {
    const error = new Error(`${label} not found.`);
    error.status = 404;
    throw error;
  }
  const row = await getRowOrNull(tableId, rowId);
  if (!row) {
    const error = new Error(`${label} not found.`);
    error.status = 404;
    throw error;
  }
  return row;
}

async function profileRole(userId) {
  const row = await getRowOrNull(PROFILES, userId);
  if (row && row.data && row.data.role) return row.data.role;
  const list = await appwrite.listRows(PROFILES, [
    { method: 'equal', attribute: 'user_id', values: [userId] },
    { method: 'limit', values: [1] },
  ]);
  const fallback = (list.rows || [])[0];
  return fallback && fallback.data ? fallback.data.role : null;
}

async function createParticipant(conversationId, userId, role, timestamp) {
  const existing = await appwrite.listRows(PARTICIPANTS, [
    { method: 'equal', attribute: 'conversation_id', values: [conversationId] },
    { method: 'equal', attribute: 'user_id', values: [userId] },
    { method: 'limit', values: [1] },
  ]);
  if (existing.rows && existing.rows.length) return existing.rows[0];
  return appwrite.createRow(
    PARTICIPANTS,
    {
      conversation_id: conversationId,
      user_id: userId,
      role,
      created_at: timestamp,
    },
    [
      readPermission(userId),
      mutationPermission('update', userId),
      mutationPermission('delete', userId),
    ],
  );
}

async function ensureConversation(taskId, businessUserId, talentUserId) {
  const existing = await appwrite.listRows(CONVERSATIONS, [
    { method: 'equal', attribute: 'task_id', values: [taskId] },
    { method: 'limit', values: [1] },
  ]);
  if (existing.rows && existing.rows.length) return existing.rows[0];

  const timestamp = now();
  const conversation = await appwrite.createRow(
    CONVERSATIONS,
    {
      task_id: taskId,
      business_user_id: businessUserId,
      talent_user_id: talentUserId,
      created_at: timestamp,
      updated_at: timestamp,
    },
    [
      ...readPermissions([businessUserId, talentUserId]),
      mutationPermission('update', businessUserId),
      mutationPermission('update', talentUserId),
      mutationPermission('delete', businessUserId),
    ],
  );
  await createParticipant(
    conversation.$id,
    businessUserId,
    'business_owner',
    timestamp,
  );
  await createParticipant(conversation.$id, talentUserId, 'talent', timestamp);
  return conversation;
}

async function submitProposal(userId, body, res) {
  const taskId = str(body.taskId);
  const proposedPrice = num(body.proposedPrice);
  const estimatedDuration = str(body.estimatedDuration);
  const message = str(body.message);

  if (!taskId) return fail(res, 'A task is required.', 400, 'invalid_request');
  if (proposedPrice === null || proposedPrice <= 0) {
    return fail(res, 'Enter a valid proposed price.', 400, 'invalid_price');
  }
  if (!estimatedDuration) {
    return fail(res, 'Enter an estimated duration.', 400, 'invalid_duration');
  }
  if (message.length < MIN_PROPOSAL_CHARS) {
    return fail(
      res,
      `Describe your proposal briefly (at least ${MIN_PROPOSAL_CHARS} characters).`,
      400,
      'invalid_message',
    );
  }
  if (message.length > 2000) {
    return fail(res, 'Your proposal message is too long.', 400, 'invalid_message');
  }

  const role = await profileRole(userId);
  if (role !== 'talent') {
    return fail(res, 'Only talent accounts can submit proposals.', 403, 'forbidden');
  }

  const task = await getRowOrThrow(TASKS, taskId, 'Task');
  const businessUserId = task.data.business_user_id;
  if (businessUserId === userId) {
    return fail(res, 'You cannot propose on your own task.', 403, 'forbidden');
  }
  if (task.data.status !== 'open') {
    return fail(res, 'This task is no longer accepting proposals.', 409, 'conflict');
  }

  const existing = await appwrite.listRows(PROPOSALS, [
    { method: 'equal', attribute: 'task_id', values: [taskId] },
    { method: 'equal', attribute: 'talent_user_id', values: [userId] },
    { method: 'limit', values: [100] },
  ]);
  if (
    (existing.rows || []).some(
      (row) => row.data && row.data.status === 'pending',
    )
  ) {
    return fail(
      res,
      'You already have a pending proposal for this task.',
      409,
      'conflict',
    );
  }

  const timestamp = now();
  const proposal = await appwrite.createRow(
    PROPOSALS,
    {
      task_id: taskId,
      talent_user_id: userId,
      business_user_id: businessUserId,
      proposed_price: proposedPrice,
      currency: str(body.currency) || 'YER',
      estimated_duration: estimatedDuration,
      message,
      status: 'pending',
      created_at: timestamp,
      updated_at: timestamp,
    },
    [
      ...readPermissions([userId, businessUserId]),
      mutationPermission('update', userId),
      mutationPermission('delete', userId),
    ],
  );

  try {
    await appwrite.updateRow(TASKS, taskId, {
      proposals_count: Number(task.data.proposals_count || 0) + 1,
      updated_at: timestamp,
    });
  } catch (error) {
    // The proposal exists even if the counter update races; keep it.
  }

  return json(res, proposal, 201);
}

async function withdrawProposal(userId, body, res) {
  const proposal = await getRowOrThrow(
    PROPOSALS,
    str(body.proposalId),
    'Proposal',
  );
  if (proposal.data.talent_user_id !== userId) {
    return fail(res, 'You can only withdraw your own proposal.', 403, 'forbidden');
  }
  if (proposal.data.status !== 'pending') {
    return fail(res, 'This proposal can no longer be withdrawn.', 409, 'conflict');
  }
  const updated = await appwrite.updateRow(PROPOSALS, proposal.$id, {
    status: 'withdrawn',
    updated_at: now(),
  });
  return json(res, updated);
}

async function acceptProposal(userId, body, res) {
  const proposal = await getRowOrThrow(
    PROPOSALS,
    str(body.proposalId),
    'Proposal',
  );
  const task = await getRowOrThrow(TASKS, proposal.data.task_id, 'Task');
  if (task.data.business_user_id !== userId) {
    return fail(res, 'Only the task owner can accept proposals.', 403, 'forbidden');
  }
  if (proposal.data.status !== 'pending') {
    return fail(res, 'This proposal can no longer be accepted.', 409, 'conflict');
  }
  if (task.data.status !== 'open') {
    return fail(res, 'This task is no longer open.', 409, 'conflict');
  }

  const accepted = await appwrite.listRows(PROPOSALS, [
    { method: 'equal', attribute: 'task_id', values: [task.$id] },
    { method: 'equal', attribute: 'status', values: ['accepted'] },
    { method: 'limit', values: [1] },
  ]);
  if (accepted.rows && accepted.rows.length) {
    return fail(
      res,
      'This task already has an accepted proposal.',
      409,
      'conflict',
    );
  }

  const timestamp = now();
  const updated = await appwrite.updateRow(PROPOSALS, proposal.$id, {
    status: 'accepted',
    updated_at: timestamp,
  });
  await appwrite.updateRow(TASKS, task.$id, {
    status: 'in_progress',
    assigned_talent_id: proposal.data.talent_user_id,
    updated_at: timestamp,
  });

  const others = await appwrite.listRows(PROPOSALS, [
    { method: 'equal', attribute: 'task_id', values: [task.$id] },
    { method: 'equal', attribute: 'status', values: ['pending'] },
    { method: 'limit', values: [100] },
  ]);
  for (const other of others.rows || []) {
    if (!other || other.$id === proposal.$id) continue;
    try {
      await appwrite.updateRow(PROPOSALS, other.$id, {
        status: 'rejected',
        updated_at: timestamp,
      });
    } catch (error) {
      // Best effort: one rejected update should not block acceptance.
    }
  }

  const conversation = await ensureConversation(
    task.$id,
    task.data.business_user_id,
    proposal.data.talent_user_id,
  );
  return json(res, { proposal: updated, conversation });
}

async function rejectProposal(userId, body, res) {
  const proposal = await getRowOrThrow(
    PROPOSALS,
    str(body.proposalId),
    'Proposal',
  );
  const task = await getRowOrThrow(TASKS, proposal.data.task_id, 'Task');
  if (task.data.business_user_id !== userId) {
    return fail(res, 'Only the task owner can reject proposals.', 403, 'forbidden');
  }
  if (proposal.data.status !== 'pending') {
    return fail(res, 'This proposal can no longer be rejected.', 409, 'conflict');
  }
  const updated = await appwrite.updateRow(PROPOSALS, proposal.$id, {
    status: 'rejected',
    updated_at: now(),
  });
  return json(res, updated);
}

async function createConversation(userId, body, res) {
  const task = await getRowOrThrow(TASKS, str(body.taskId), 'Task');
  const businessUserId = task.data.business_user_id;
  const talentUserId = task.data.assigned_talent_id;
  if (!talentUserId) {
    return fail(
      res,
      'This task does not have an assigned talent yet.',
      409,
      'conflict',
    );
  }
  if (userId !== businessUserId && userId !== talentUserId) {
    return fail(
      res,
      'You are not a participant in this task.',
      403,
      'forbidden',
    );
  }
  const conversation = await ensureConversation(
    task.$id,
    businessUserId,
    talentUserId,
  );
  return json(res, conversation);
}

async function sendMessage(userId, body, res) {
  const conversationId = str(body.conversationId);
  const content = str(body.content);
  const attachmentFileId = str(body.attachmentFileId) || null;
  const messageType = attachmentFileId ? 'file' : 'text';

  if (!conversationId) {
    return fail(res, 'A conversation is required.', 400, 'invalid_request');
  }
  if (messageType === 'text' && !content) {
    return fail(res, 'Write a message first.', 400, 'invalid_message');
  }
  if (content.length > 4000) {
    return fail(res, 'Your message is too long.', 400, 'invalid_message');
  }

  const conversation = await getRowOrThrow(
    CONVERSATIONS,
    conversationId,
    'Conversation',
  );
  const businessUserId = conversation.data.business_user_id;
  const talentUserId = conversation.data.talent_user_id;
  if (userId !== businessUserId && userId !== talentUserId) {
    return fail(
      res,
      'You are not a participant in this conversation.',
      403,
      'forbidden',
    );
  }
  const otherUserId =
    userId === businessUserId ? talentUserId : businessUserId;

  const timestamp = now();
  const message = await appwrite.createRow(
    MESSAGES,
    {
      conversation_id: conversationId,
      sender_user_id: userId,
      message_type: messageType,
      content,
      attachment_file_id: attachmentFileId,
      is_deleted: false,
      created_at: timestamp,
    },
    [
      ...readPermissions([userId, otherUserId]),
      mutationPermission('update', userId),
      mutationPermission('delete', userId),
    ],
  );

  try {
    await appwrite.updateRow(CONVERSATIONS, conversationId, {
      last_message_id: message.$id,
      last_message_at: timestamp,
      updated_at: timestamp,
    });
  } catch (error) {
    // The message is delivered even if the conversation preview lags.
  }

  return json(res, message, 201);
}

async function submitDelivery(userId, body, res) {
  const taskId = str(body.taskId);
  const proposalId = str(body.proposalId);
  const description = str(body.description);
  const externalUrl = str(body.externalUrl) || null;

  if (!taskId || !proposalId) {
    return fail(res, 'Missing task or proposal.', 400, 'invalid_request');
  }
  if (description.length < MIN_DELIVERY_CHARS) {
    return fail(
      res,
      `Describe the delivery briefly (at least ${MIN_DELIVERY_CHARS} characters).`,
      400,
      'invalid_description',
    );
  }
  if (externalUrl && !/^https?:\/\//i.test(externalUrl)) {
    return fail(
      res,
      'Enter a valid link starting with http:// or https://.',
      400,
      'invalid_url',
    );
  }

  const task = await getRowOrThrow(TASKS, taskId, 'Task');
  if (task.data.assigned_talent_id !== userId) {
    return fail(
      res,
      'Only the assigned talent can submit a delivery.',
      403,
      'forbidden',
    );
  }
  if (!['in_progress', 'submitted'].includes(task.data.status)) {
    return fail(
      res,
      'This task is not ready for a delivery.',
      409,
      'conflict',
    );
  }

  const proposal = await getRowOrThrow(PROPOSALS, proposalId, 'Proposal');
  if (
    proposal.data.task_id !== taskId ||
    proposal.data.talent_user_id !== userId ||
    proposal.data.status !== 'accepted'
  ) {
    return fail(
      res,
      'This delivery is not linked to an accepted proposal.',
      409,
      'conflict',
    );
  }

  const businessUserId = task.data.business_user_id;
  const timestamp = now();
  const delivery = await appwrite.createRow(
    DELIVERIES,
    {
      task_id: taskId,
      proposal_id: proposalId,
      talent_user_id: userId,
      business_user_id: businessUserId,
      description,
      external_url: externalUrl,
      status: 'pending_review',
      created_at: timestamp,
      updated_at: timestamp,
    },
    [
      ...readPermissions([userId, businessUserId]),
      mutationPermission('update', userId),
      mutationPermission('update', businessUserId),
      mutationPermission('delete', userId),
    ],
  );

  try {
    await appwrite.updateRow(TASKS, taskId, {
      status: 'submitted',
      updated_at: timestamp,
    });
  } catch (error) {
    // The delivery exists; the task status is a best-effort sync.
  }

  return json(res, delivery, 201);
}

async function reviewDelivery(userId, body, res) {
  const status = str(body.status);
  if (status !== 'approved' && status !== 'revision_requested') {
    return fail(res, 'Invalid delivery status.', 400, 'invalid_status');
  }
  const revisionNote = str(body.revisionNote) || null;
  if (status === 'revision_requested' && !revisionNote) {
    return fail(
      res,
      'Describe what needs to change.',
      400,
      'invalid_note',
    );
  }
  if (revisionNote && revisionNote.length > 1000) {
    return fail(res, 'The revision note is too long.', 400, 'invalid_note');
  }

  const delivery = await getRowOrThrow(
    DELIVERIES,
    str(body.deliveryId),
    'Delivery',
  );
  const task = await getRowOrThrow(TASKS, delivery.data.task_id, 'Task');
  if (task.data.business_user_id !== userId) {
    return fail(
      res,
      'Only the task owner can review deliveries.',
      403,
      'forbidden',
    );
  }
  if (delivery.data.status !== 'pending_review') {
    return fail(
      res,
      'This delivery has already been reviewed.',
      409,
      'conflict',
    );
  }

  const timestamp = now();
  const updated = await appwrite.updateRow(DELIVERIES, delivery.$id, {
    status,
    revision_note: status === 'revision_requested' ? revisionNote : null,
    reviewed_at: timestamp,
    updated_at: timestamp,
  });

  try {
    await appwrite.updateRow(TASKS, task.$id, {
      status: status === 'approved' ? 'completed' : 'in_progress',
      updated_at: timestamp,
    });
  } catch (error) {
    // The review is recorded; the task status is a best-effort sync.
  }

  return json(res, updated);
}

const handlers = {
  'proposal.submit': submitProposal,
  'proposal.withdraw': withdrawProposal,
  'proposal.accept': acceptProposal,
  'proposal.reject': rejectProposal,
  'conversation.create': createConversation,
  'message.send': sendMessage,
  'delivery.submit': submitDelivery,
  'delivery.review': reviewDelivery,
};

module.exports = async ({ req, res, log, error }) => {
  appwrite.configure({ apiKey: header(req, 'x-appwrite-key') });

  const userId = header(req, 'x-appwrite-user-id');
  if (!userId) {
    return fail(res, 'Please sign in again.', 401, 'unauthorized');
  }

  const body = parseBody(req);
  if (body === null) {
    return fail(res, 'Invalid request body.', 400, 'invalid_request');
  }

  const action = str(body.action);
  const handler = handlers[action];
  if (!handler) {
    return fail(res, 'Unknown action.', 400, 'unknown_action');
  }

  try {
    return await handler(userId, body, res);
  } catch (err) {
    error(`${action} failed: ${err && err.message ? err.message : err}`);
    const status = Number(err && err.status);
    if (status === 404) {
      return fail(res, 'The requested item was not found.', 404, 'not_found');
    }
    if (Number.isFinite(status) && status >= 400 && status < 500) {
      return fail(res, err.message || 'Request failed.', status, 'request_failed');
    }
    return fail(
      res,
      'Something went wrong. Please try again.',
      500,
      'server_error',
    );
  }
};
