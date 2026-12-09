'use strict';

const ENDPOINT = (
  process.env.APPWRITE_ENDPOINT ||
  process.env.APPWRITE_FUNCTION_API_ENDPOINT ||
  'https://cloud.appwrite.io/v1'
).replace(/\/$/, '');
const PROJECT_ID = process.env.APPWRITE_PROJECT_ID || process.env.APPWRITE_FUNCTION_PROJECT_ID;
const DATABASE_ID = process.env.APPWRITE_DATABASE_ID || 'aden_marketplace';
const BUCKET_ID = process.env.APPWRITE_BUCKET_ID || 'marketplace-files';
let runtimeApiKey = null;

function apiKey() {
  return runtimeApiKey || process.env.APPWRITE_API_KEY || process.env.APPWRITE_FUNCTION_API_KEY;
}

function configure({ apiKey: supplied } = {}) {
  if (typeof supplied === 'string' && supplied.trim()) {
    runtimeApiKey = supplied.trim();
  }
}

function assertConfigured() {
  if (!PROJECT_ID || !apiKey()) {
    throw new Error('APPWRITE_PROJECT_ID and Appwrite API key must be set.');
  }
}

async function api(path, { method = 'GET', body, headers = {} } = {}) {
  assertConfigured();
  const response = await fetch(`${ENDPOINT}${path}`, {
    method,
    headers: {
      'X-Appwrite-Project': PROJECT_ID,
      'X-Appwrite-Key': apiKey(),
      'content-type': 'application/json',
      ...headers,
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const text = await response.text();
  let payload = null;
  if (text) {
    try {
      payload = JSON.parse(text);
    } catch {
      payload = { message: text };
    }
  }
  if (!response.ok) {
    const error = new Error(payload?.message || `Appwrite request failed (${response.status}).`);
    error.status = response.status;
    throw error;
  }
  return payload;
}

function rowPath(tableId, rowId = '') {
  const base = `/tablesdb/${DATABASE_ID}/tables/${tableId}/rows`;
  return rowId ? `${base}/${rowId}` : base;
}

function normalizeRow(row) {
  if (!row || typeof row !== 'object' || row.data) return row;
  const data = {};
  for (const [key, value] of Object.entries(row)) {
    if (!key.startsWith('$')) data[key] = value;
  }
  return { ...row, data };
}

function normalizeList(payload) {
  if (!payload || !Array.isArray(payload.rows)) return payload;
  return { ...payload, rows: payload.rows.map(normalizeRow) };
}

async function getRow(tableId, rowId) {
  return normalizeRow(await api(rowPath(tableId, rowId)));
}

async function listRows(tableId, queries) {
  const params = new URLSearchParams();
  for (const query of queries) params.append('queries[]', JSON.stringify(query));
  return normalizeList(await api(`${rowPath(tableId)}?${params.toString()}`));
}

async function createRow(tableId, data, permissions) {
  return normalizeRow(await api(rowPath(tableId), {
    method: 'POST',
    body: {
      rowId: 'unique()',
      data,
      ...(permissions ? { permissions } : {}),
    },
  }));
}

async function updateRow(tableId, rowId, data) {
  return normalizeRow(await api(rowPath(tableId, rowId), { method: 'PATCH', body: { data } }));
}

async function deleteRow(tableId, rowId) {
  return api(rowPath(tableId, rowId), { method: 'DELETE' });
}

async function listAllRows(tableId, queries, max = 1000) {
  const rows = [];
  let offset = 0;
  const pageSize = 100;
  while (rows.length < max) {
    const page = await listRows(tableId, [
      ...queries,
      { method: 'limit', values: [pageSize] },
      { method: 'offset', values: [offset] },
    ]);
    const pageRows = page.rows || [];
    rows.push(...pageRows);
    if (pageRows.length < pageSize) break;
    offset += pageSize;
  }
  return rows.slice(0, max);
}

async function uploadFile({ bytes, fileName, mimeType, permissions }) {
  assertConfigured();
  const form = new FormData();
  form.append('fileId', 'unique()');
  form.append('file', new Blob([bytes], { type: mimeType }), fileName);
  for (const permission of permissions || []) {
    form.append('permissions[]', permission);
  }
  const response = await fetch(`${ENDPOINT}/storage/buckets/${BUCKET_ID}/files`, {
    method: 'POST',
    headers: {
      'X-Appwrite-Project': PROJECT_ID,
      'X-Appwrite-Key': apiKey(),
    },
    body: form,
  });
  const text = await response.text();
  let payload = null;
  if (text) {
    try {
      payload = JSON.parse(text);
    } catch {
      payload = { message: text };
    }
  }
  if (!response.ok) {
    const error = new Error(payload?.message || `Could not upload file (${response.status}).`);
    error.status = response.status;
    throw error;
  }
  return payload;
}

async function deleteFile(fileId) {
  return api(`/storage/buckets/${BUCKET_ID}/files/${fileId}`, {
    method: 'DELETE',
  });
}

async function getFileMeta(fileId) {
  return api(`/storage/buckets/${BUCKET_ID}/files/${fileId}`);
}

async function downloadFile(fileId) {
  assertConfigured();
  const response = await fetch(
    `${ENDPOINT}/storage/buckets/${BUCKET_ID}/files/${fileId}/download`,
    {
      headers: {
        'X-Appwrite-Project': PROJECT_ID,
        'X-Appwrite-Key': apiKey(),
      },
    },
  );
  if (!response.ok) {
    throw new Error(`Could not download attachment (${response.status}).`);
  }
  return Buffer.from(await response.arrayBuffer());
}

function canRead(permissions, userId) {
  return (
    permissions.includes('read("any")') ||
    permissions.includes(`read("user:${userId}")`) ||
    permissions.includes(`read("users")`)
  );
}

module.exports = {
  DATABASE_ID,
  BUCKET_ID,
  configure,
  getRow,
  listRows,
  listAllRows,
  createRow,
  updateRow,
  deleteRow,
  getFileMeta,
  downloadFile,
  uploadFile,
  deleteFile,
  canRead,
};
