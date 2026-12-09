# ai-delete-conversation Appwrite Function

Trusted cascade delete for AI conversations. Removing a conversation from the
client must remove its messages, attachment files, generated files, and the
conversation row. Doing that safely requires a trusted Appwrite Function.

## Environment variables

| Variable | Required | Default | Purpose |
| --- | --- | --- | --- |
| `APPWRITE_ENDPOINT` | yes | `https://cloud.appwrite.io/v1` | Project endpoint |
| `APPWRITE_PROJECT_ID` | yes | — | `6addb834003d335e514e` |
| `APPWRITE_API_KEY` | yes | — | Server key with rows read/write and files read/write |
| `APPWRITE_DATABASE_ID` | no | `aden_marketplace` | TablesDB database |
| `APPWRITE_BUCKET_ID` | no | `marketplace-files` | Attachment/generated-file bucket |

## Deploy

```bash
appwrite functions create \
  --functionId ai-delete-conversation \
  --name "AI Delete Conversation" \
  --runtime node-22 \
  --execute users \
  --entrypoint src/main.js \
  --path appwrite-functions/ai-delete-conversation

appwrite functions createDeployment \
  --functionId ai-delete-conversation \
  --entrypoint src/main.js \
  --activate true \
  --code appwrite-functions/ai-delete-conversation
```

## Behavior

- Rejects calls without `x-appwrite-user-id`.
- Verifies the conversation row belongs to the caller.
- Deletes message attachment files, message rows, generated files and rows,
  then the conversation row.
- Keeps `ai_usage` rows so deleting a conversation cannot reset the AI quota.
