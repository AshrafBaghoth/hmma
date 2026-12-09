# ai-generate-file Appwrite Function

Turns an assistant response into a downloadable file. The function verifies the
caller owns the conversation, writes the file to `marketplace-files` with
owner-only permissions, and records it in `ai_generated_files`. Content is
stored as UTF-8 text for `csv`, `txt`, `md`, and `json`.

## Environment variables

| Variable | Required | Default | Purpose |
| --- | --- | --- | --- |
| `APPWRITE_ENDPOINT` | yes | `https://cloud.appwrite.io/v1` | Project endpoint |
| `APPWRITE_PROJECT_ID` | yes | — | `6addb834003d335e514e` |
| `APPWRITE_API_KEY` | yes | — | Server key with rows read/write and files read/write |
| `APPWRITE_DATABASE_ID` | no | `aden_marketplace` | TablesDB database |
| `APPWRITE_BUCKET_ID` | no | `marketplace-files` | Target bucket |
| `MAX_GENERATED_FILE_BYTES` | no | `2097152` | Max UTF-8 file size |

## Deploy

```bash
appwrite functions create \
  --functionId ai-generate-file \
  --name "AI Generate File" \
  --runtime node-22 \
  --execute users \
  --entrypoint src/main.js \
  --path appwrite-functions/ai-generate-file

appwrite functions createDeployment \
  --functionId ai-generate-file \
  --entrypoint src/main.js \
  --activate true \
  --code appwrite-functions/ai-generate-file
```

## Security behavior

- Rejects calls without `x-appwrite-user-id`.
- Verifies the conversation row belongs to the caller.
- Only writes fixed text formats; never executes content or makes upstream calls.
- Applies owner-only permissions to both the storage file and the row.
