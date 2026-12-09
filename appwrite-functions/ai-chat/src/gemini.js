'use strict';

const API_KEY = process.env.GEMINI_API_KEY;
const MODEL = process.env.GEMINI_MODEL || 'gemini-3.5-flash-lite';
const TIMEOUT_MS = Number(process.env.GEMINI_TIMEOUT_MS || 45000);
const MAX_OUTPUT_TOKENS = Number(process.env.GEMINI_MAX_OUTPUT_TOKENS || 2048);

async function generate({ systemPrompt, history, message, attachments }) {
  if (!API_KEY) {
    const error = new Error('AI service is not configured.');
    error.status = 500;
    throw error;
  }

  const contents = history.map((item) => ({
    role: item.role === 'assistant' ? 'model' : 'user',
    parts: [{ text: item.content }],
  }));

  const userParts = [{ text: message }];
  for (const attachment of attachments) {
    if (attachment.inlineData) {
      userParts.push({ inlineData: attachment.inlineData });
    } else if (attachment.text) {
      userParts.push({
        text: `\n\n[Attached file: ${attachment.name}]\n${attachment.text}`,
      });
    }
  }
  contents.push({ role: 'user', parts: userParts });

  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), TIMEOUT_MS);
  let response;
  try {
    response = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(MODEL)}:generateContent?key=${encodeURIComponent(API_KEY)}`,
      {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        signal: controller.signal,
        body: JSON.stringify({
          system_instruction: { parts: [{ text: systemPrompt }] },
          contents,
          generationConfig: {
            temperature: 0.4,
            maxOutputTokens: MAX_OUTPUT_TOKENS,
          },
        }),
      },
    );
  } catch (error) {
    const failure = new Error(
      error.name === 'AbortError'
        ? 'The AI service timed out. Please try again.'
        : 'The AI service is unavailable. Please try again.',
    );
    failure.status = error.name === 'AbortError' ? 504 : 502;
    throw failure;
  } finally {
    clearTimeout(timer);
  }

  const payload = await response.json().catch(() => null);
  if (!response.ok) {
    const failure = new Error(
      response.status === 429
        ? 'AI usage limit reached. Please try again later.'
        : 'The AI service could not complete this request.',
    );
    failure.status = response.status === 429 ? 429 : 502;
    failure.providerMessage = payload?.error?.message;
    throw failure;
  }

  const candidate = payload?.candidates?.[0];
  const content = (candidate?.content?.parts || [])
    .map((part) => part.text || '')
    .join('')
    .trim();
  if (!content) {
    const failure = new Error('The assistant returned an empty response.');
    failure.status = 502;
    failure.blockReason = candidate?.finishReason;
    throw failure;
  }

  return {
    content,
    model: MODEL,
    inputTokens: payload?.usageMetadata?.promptTokenCount || 0,
    outputTokens: payload?.usageMetadata?.candidatesTokenCount || 0,
  };
}

module.exports = { generate, MODEL };
