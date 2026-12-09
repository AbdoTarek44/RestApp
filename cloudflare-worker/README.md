# V15 character/reward service

See V15-PACKAGE.md and RELEASE.md at the repository root. `rewards.js` owns server-side entitlement/counters and CAS guards; `reward-api.js` verifies conversation role counts through Firestore aggregations without fetching text. Client-provided counters/unlock claims are not accepted. Starter IDs are always selectable; earned ownership is permanent across rule changes. `/profile/avatar` accepts legacy V14 choices for compatibility and validates V15 reward ownership. New APIs are authenticated; admin mutations also require live recent allowlisted Google auth and same Origin.

Artwork is immutable under existing downloads KV `art/v15/{knownId}.png`, served through an explicit catalog allowlist; it contains no user information. Client artwork is bundled. Public Pages still does not proxy private/reward/admin endpoints. Reward state and per-conversation baselines are server-only and removed on account erasure; aggregate unlock totals remain. No new secrets or broadened Firestore rules.

# V14 service management

`access-*` implements verified-Google admission, quotas, random targeted/expiring codes and waitlist requests. Server-only membership/config documents gate owner rules and private APIs. `member-api` / `usage` collect bounded foreground measurements and private avatar preferences; the admin gets aggregates only. Existing admin authorization still requires a recent verified allowlisted Google session and a live enabled account. Writes additionally require same Origin.

`provider-config` stores tested provider credentials as AES-256-GCM envelopes; `MAALISH_CONFIG_KEK` must be a durable 32-byte base64 Worker secret with a private backup. Never regenerate during redeploy. Runtime refresh is cached for five seconds; test-before-activation and version checks prevent stale overwrites. Reply providers are OpenAI/Gemini at fixed hosts; audio is OpenAI. Provider status never returns credentials. `OPENAI_API_KEY` remains the initial/fallback secret when no corresponding configuration exists. Malformed/decryption-failed saved configurations fail closed. No automatic cross-provider retry occurs. A model/key availability test for audio does not prove ASR accuracy.

Membership, invitations, requests, encrypted candidates/configuration and metrics have no public Firestore read/write grants. Public Pages exposes only explicit download/site paths; its Worker is not a private API proxy. Downloads count link GET requests separately from first-launch reports. Retention uses exact UTC days after new admission, excludes admin/migrated accounts and incomplete observation days, and is suppressed when capped.

69 Worker tests pass, including invitation races/idempotency/re-approval, provider crypto/activation/rollback, Gemini streaming, metrics bounds and existing voice/chat regressions. See the repository release notes for CI/client and live service results.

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


## Public download page

The existing Worker origin `/` serves the public Arabic Maalish landing page; `/admin` stays protected. Page source is in `landing/`; regenerate its embedded module with `python scripts/build_landing_assets.py`. No third-party scripts, tracking, external fonts or auth are required for the public page.

`/download/android` redirects to the versioned APK route. The signed V12 APK (0.12.0+13, 57,040,126 bytes) is the previously verified artifact, compatible with the active OpenAI server, not a newly rebuilt Android package. `/api/release` exposes public version/size/hash metadata and `/download/sha256` exposes the file fingerprint.

The `MAALISH_DOWNLOADS` Workers KV binding stores four immutable APK chunks (each at most 16MiB). The Worker streams selected chunks with a bounded buffer, validates chunk lengths and supports HEAD, ETags and single byte ranges for resumable downloads. Only the compiled manifest's known keys can be read; there is no public upload or arbitrary key endpoint. The APK is not committed to source or dependent on an expiring Actions artifact. KV storage/read quotas still apply. For a new version, upload every chunk first and verify the complete file before publishing a new immutable manifest/file path; never overwrite a versioned artifact with different bytes.

31 server tests pass, including download reconstruction, byte-range/suffix boundaries, conditional requests, missing/corrupt storage and public/static method handling. Live full-file download matched SHA-256 `66814dc1676c5f09c85a560289165cdf012f2a54d70f5e6afccbbff06a8702f9`; a range across a chunk boundary matched the local file. Desktop visual QA, 390px no-horizontal-overflow DOM check, loaded assets and FAQ interaction passed; no console errors. Mobile viewport screenshot capture was unavailable, so only its DOM/layout width was checked.


## V13 voice and streaming

`POST /chat` accepts `stream:true` for SSE events `start`, `delta`, `done`, `error`. Existing JSON clients remain supported. Only the first JSON `text` field is incrementally decoded, including split UTF-8/JSON escapes. Completed metadata is normalized with the same acute-safety override. Stream generation has a 15-second provider deadline; token usage is counted once after completion and telemetry does not delay the final frame. Disconnect aborts upstream; interrupted replies do not become completed client history.

Authenticated `/voice/{conversationId}/{voiceId}` POST accepts bounded mono AAC M4A, `Content-Type: audio/mp4`, `x-duration-ms` 500..90000, maximum 560000 bytes. GET returns private no-store audio to its owner; DELETE `/voice/{conversationId}` purges recordings. Audio/claims are private Firestore child documents with atomic create/update and unchanged-parent/account preconditions; no additional bucket or public URL is required. OpenAI `gpt-transcribe` performs internal ASR using the existing private key. No provider identity is added to the mobile short notice; the full policy and explicit voice disclosure explain processing/retention. See [the package contract](../V13-PACKAGE.md).

Official API references: [file transcription](https://developers.openai.com/api/docs/guides/speech-to-text) and [Responses streaming](https://developers.openai.com/api/docs/guides/streaming-responses). Physical Android recording/Google restore and notification receipt still require device checks on the final APK.
