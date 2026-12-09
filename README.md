# Aden Freelance Marketplace

Flutter client for a talent/business-owner marketplace backed by Appwrite
(Auth, TablesDB, Storage, Functions), with an AI Work Assistant powered by
Gemini through a trusted Appwrite Function.

## Run

```bash
flutter pub get
flutter run
```

Appwrite project: `6addb834003d335e514e` (region `fra`).
Database: `aden_marketplace`. Bucket: `marketplace-files`.

## Checks

```bash
flutter analyze
flutter test
```

## AI Work Assistant

The Flutter app never calls Gemini directly. It invokes the `ai-chat` Appwrite
Function, which validates the user, conversation, task access, attachments and
quota before calling Gemini.

Function code: `appwrite-functions/ai-chat/`.
Deployment, environment variables, required API scopes and security behavior:
`appwrite-functions/ai-chat/README.md`.

A second trusted function, `ai-tools` (`appwrite-functions/ai-tools/`), supports
the assistant:

- `action: 'generateFile'` turns an assistant response into a downloadable
  `csv`, `txt`, `md`, or `json` file.
- `action: 'deleteConversation'` cascades conversation deletes to messages,
  attachments, and generated files.

Required manual step after deploy: set `GEMINI_API_KEY` in the `ai-chat`
function's environment variables. Deploy `ai-chat` and `ai-tools`; scope details
are in `appwrite-functions/ai-chat/README.md` and `DATABASE.md`.
