'use strict';

const ENDPOINT = (
  process.env.APPWRITE_ENDPOINT ||
  process.env.APPWRITE_FUNCTION_API_ENDPOINT ||
  'https://cloud.appwrite.io/v1'
).replace(/\/$/, '');
const PROJECT_ID = process.env.APPWRITE_PROJECT_ID || process.env.APPWRITE_FUNCTION_PROJECT_ID;
const API_KEY = process.env.APPWRITE_API_KEY || process.env.APPWRITE_FUNCTION_API_KEY;
const DATABASE_ID = process.env.APPWRITE_DATABASE_ID || 'aden_marketplace';
const BUCKET_ID = process.env.APPWRITE_BUCKET_ID || 'marketplace-files';

function assertConfigured() {
  if (!PROJECT_ID || !API_KEY) {
    throw new Error('APPWRITE_PROJECT_ID and APPWRITE_API_KEY must be set.');
  }
}

async function api(path, { method = 'GET', body } = {}) {
  assertConfigured();
  const response = await fetch(`${ENDPOINT}${path}`, {
    method,
    headers: {
      'X-Appwrite-Project': PROJECT_ID,
      'X-Appwrite-Key': API_KEY,
      'content-type': 'application/json',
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

async function getRow(tableId, rowId) {
  return api(rowPath(tableId, rowId));
}

async function listRows(tableId, queries) {
  const params = new URLSearchParams();
  for (const query of queries) {
    params.append('queries[]', JSON.stringify(query));
  }
  return api(`${rowPath(tableId)}?${params.toString()}`);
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

async function deleteRow(tableId, rowId) {
  return api(rowPath(tableId, rowId), { method: 'DELETE' });
}

async function deleteFile(fileId) {
  return api(`/storage/buckets/${BUCKET_ID}/files/${fileId}`, {
    method: 'DELETE',
  });
}

module.exports = {
  getRow,
  listAllRows,
  deleteRow,
  deleteFile,
};
