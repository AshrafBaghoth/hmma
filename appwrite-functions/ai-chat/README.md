# ai-chat Appwrite Function

Secure Gemini proxy for the AI Work Assistant. The Flutter client calls
`functions.createExecution(functionId: 'ai-chat', ...)` with the signed-in
user's session. Gemini and Appwrite server keys stay in this function's
environment.

## Environment variables

| Variable | Required | Default | Purpose |
| --- | --- | --- | --- |
| `GEMINI_API_KEY` | yes | — | Google AI Studio / Gemini API key |
| `GEMINI_MODEL` | no | `gemini-3.5-flash-lite` | Any Gemini model that supports the inputs you enable |
| `GEMINI_TIMEOUT_MS` | no | `45000` | Upstream request timeout |
| `GEMINI_MAX_OUTPUT_TOKENS` | no | `2048` | Response cap |
| `APPWRITE_ENDPOINT` | yes | `https://cloud.appwrite.io/v1` | Project endpoint |
| `APPWRITE_PROJECT_ID` | no | injected by Appwrite | `6addb834003d335e514e` |
| `APPWRITE_API_KEY` | no | — | Do not set; use the runtime `x-appwrite-key` header |
| `APPWRITE_DATABASE_ID` | no | `aden_marketplace` | TablesDB database |
| `APPWRITE_BUCKET_ID` | no | `marketplace-files` | Attachment bucket |
| `AI_DAILY_MESSAGE_LIMIT` | no | `100` | Requests per user per rolling 24h |
| `MAX_MESSAGE_CHARS` | no | `8000` | Max user message length |
| `MAX_HISTORY_MESSAGES` | no | `12` | Prior turns sent to Gemini |
| `MAX_ATTACHMENTS` | no | `4` | Attachments per request |
| `MAX_ATTACHMENT_BYTES` | no | `8388608` | Per-attachment size cap |

Appwrite provides `APPWRITE_FUNCTION_API_KEY` only at build time. At runtime the
function reads the ephemeral key from the `x-appwrite-key` request header and
passes it to its Appwrite REST calls.

## Required function scopes

- `rows.read`, `rows.write` on `aden_marketplace` (tables `ai_conversations`,
  `ai_messages`, `ai_usage`, `tasks`)
- `files.read` on `marketplace-files`

## Deploy

```bash
# from the repo root, with the Appwrite CLI logged in to the project
appwrite functions create \
  --functionId ai-chat \
  --name "AI Chat" \
  --runtime node-22 \
  --execute users \
  --entrypoint src/main.js \
  --path appwrite-functions/ai-chat

appwrite functions createDeployment \
  --functionId ai-chat \
  --entrypoint src/main.js \
  --activate true \
  --code appwrite-functions/ai-chat
```

Then set the variables above in **Functions → AI Chat → Settings → Environment
variables**. Never put `GEMINI_API_KEY` or `APPWRITE_API_KEY` in Flutter code or
in the repository.

## Security behavior

- Rejects calls without `x-appwrite-user-id` (no anonymous executions).
- Uses the per-execution `x-appwrite-key` header for Appwrite REST calls.
- Verifies the conversation row belongs to the caller.
- Treats `ai_conversations.task_id` as authoritative; a mismatched request
  `taskId` is rejected.
- Verifies the caller is the assigned talent or the task owner before adding
  task context.
- Loads prior turns server-side from `ai_messages`; client-supplied history is
  no longer trusted.
- Verifies each attachment grants read access to the caller before download.
- Enforces extension, MIME type, and size limits on every attachment.
- Reserves a pending `ai_usage` row before calling Gemini (fail closed) and
  marks it completed or failed afterwards.
- Enforces a rolling 24h per-user quota using `ai_usage`.
- Never executes code, changes task state, or messages clients.
- Returns generic client-safe errors with stable `code` values; provider
  details are logged only.
