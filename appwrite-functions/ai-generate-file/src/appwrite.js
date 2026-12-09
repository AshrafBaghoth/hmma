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

async function createRow(tableId, data, permissions) {
  return api(rowPath(tableId), {
    method: 'POST',
    body: {
      rowId: 'unique()',
      data,
      ...(permissions ? { permissions } : {}),
    },
  });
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
      'X-Appwrite-Key': API_KEY,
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

module.exports = {
  DATABASE_ID,
  BUCKET_ID,
  getRow,
  createRow,
  uploadFile,
  deleteFile,
};
