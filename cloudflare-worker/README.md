# Maalish reply service — OpenAI migration

The active Android client calls `/chat` on the Cloudflare Worker. Firebase still handles authentication/data/notifications; OpenAI now generates replies. The older `backend/` service is not on this active route.

## Runtime configuration

- `OPENAI_API_KEY`: Cloudflare secret only. Set with `wrangler secret put OPENAI_API_KEY` from a trusted local terminal or the Worker Variables and Secrets panel. Never put it in source, Android defines, public config, logs, or a chat.
- `MAALISH_MODEL`: `gpt-6.1-terra`. Uses Responses API with reasoning effort `none`, the configured temperature/output cap and a 12-second deadline.
- Existing Firebase project, admin allowlist, Google operations credential, rate-limit binding and notification cron remain required/unchanged.

The request uses `store:false`, explicit recent messages plus the existing summary/memory, and strict JSON Schema for the unchanged mobile reply contract. No hosted conversation IDs are used. `store:false` disables stored Response application state, not all provider retention; see OpenAI data controls and the public privacy policy. Short-context summary deferral remains active. Input/output token counts map to the existing dashboard counters; OpenAI output tokens already include reasoning tokens and are counted once. No automatic Gemini fallback exists.

Errors, refusals, incomplete responses and malformed JSON return a generic retryable 502 without provider bodies or credentials. Existing Firebase authentication, rate limiting and server acute-safety overrides remain in place. Server timing uses `ai`; current mobile builds accept this generic timing name without a rebuild.

## Validation

Run `node --test cloudflare-worker/test/*.test.js` from the repo root. The 25 tests cover authentication, limits, safety, private data, notifications and the OpenAI request/response contract. Synthetic live checks exercise short Egyptian Arabic replies, continuation from a summary, and a safety case. Model access and live request success must be verified before switching the deployed Worker. Actual latency varies; changing providers is not a promise of lower latency.

## Rotation and rollout

Rotate any API key pasted into a conversation. Update the `OPENAI_API_KEY` Worker secret before revoking the old active key to avoid downtime. Keep the secret server-side; use secret-preserving deployments. Public policy must identify OpenAI as the response processor. Existing unused Gemini credentials may be retained only for an explicit rollback; no request is routed there by this code. Confirm `/health` reports `provider:openai`, then use a synthetic Firebase identity to verify `/chat`. Remove the temporary identity and generated records after verification.

Official references: https://developers.openai.com/api/docs/guides/structured-outputs and https://developers.openai.com/api/docs/models/gpt-6.1-terra .
