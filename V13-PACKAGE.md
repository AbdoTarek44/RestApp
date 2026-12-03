# V13 package — 3 December 2026

Version 0.13.0+14 uses the approved permanent `com.increase.maalish` identity and a new Firebase Android app in the **same** project. The old preview signing cache no longer exists; the owner approved a new install alongside it. Google users recover synced conversations with the same account; unsynced local data and anonymous guest identities are not automatically migrated. Keep the previous app installed during verification. The permanent key is backed up locally and in GitHub Actions secrets; the build verifies the certificate and never generates a replacement key. This is a direct-download preview, not a Play Store release.

## Accepted behavior

- Home draft is sent once and cleared only after local persistence. Declining the service disclosure preserves the draft.
- Selected Home mood passes into the new chat without another mood prompt; otherwise first send asks once. Opening history for reading asks nothing.
- Microphone holds record actual AAC voice, release stops into preview, upward slide locks, locked stop previews, explicit send/cancel. Maximum 90 seconds / 560 KB. Permission and native-start races cannot leave hidden recording; backgrounding stops into preview. Voice stays a playable voice bubble after restart and on another device. Internal transcript is private model context, never rendered as a text message.
- Opt-in streaming `/chat` starts displaying reply text before the remaining structured metadata. Existing clients keep JSON replies. Only completed replies enter history; interrupted replies retain the user's message and offer explicit retry. First-text latency is measured separately from total generation time. Acute server safety signals reach the app at stream start.

## Private voice API

Authenticated POST/GET `/voice/{conversationId}/{voiceId}` and DELETE `/voice/{conversationId}`. IDs are 20–40 alphanumeric characters, bound to the token UID; no public URL, token-in-URL, or admin playback. Parent conversation must exist and remain active. Audio format, duration and bytes are bounded before ASR. OpenAI `gpt-transcribe` understands the recording internally. Atomic hash/duration claims prevent duplicate processing; short in-flight conflicts require explicit retry. Provider errors never return provider bodies.

Audio bytes, transcript and processing claim are in the default-denied `users/{uid}/conversations/{cid}/voice/{id}` collection. A 90-second mono 48 kbps AAC recording fits within Firestore's document limit; the byte cap is enforced on client and server. Final writes verify unchanged conversation/account snapshots and the original claim revision to prevent resurrection during deletion. User message documents contain only the voice placeholder, ID, duration and private transcript, with immutable validated fields; device file paths never leave the device. New clients remove remote recordings after a conversation tombstone, retaining an outbox on failure. Account deletion recursively purges all voice documents. Legacy clients cannot create voice; after rollout, upgrade all test devices so conversation deletion performs the audio purge. The feature disclosure and full public privacy policy explain voice processing and retention.

## Validation and delivery

Worker suite covers existing auth/admin/push/download behavior plus stream decoding/UTF-8/early text/incomplete responses, audio authentication/ownership/limits/idempotency/retry/deletion races. Flutter tests cover persistence, Home routing/disclosure/draft/mood and microphone permission/start/lock/release races. Firebase CLI dry-run compiles the rules. Live synthetic checks must verify voice playback/erasure, actual ASR and first-text/total timing after deployment. Physical Android microphone/FCM/upgrade checks remain for the owner on the completed APK; do not claim them from unit tests.

Keep the current public V12 download until the signed V13 artifact passes certificate/package/version checks and a complete download hash/range verification. Publish all changes as one package; keep V12's immutable APK route available for rollback.


Signed Android build succeeded in GitHub Actions run 47155138866 at client commit `5b7726cec0d235dc2437e1a68a76b4cb002120c1` after updating the lint runtime to JDK 21. The APK contains package `com.increase.maalish`, version 0.13.0 (14), minSdk 24, the registered candidate Firebase app, and unchanged Increase/logo artwork. Local apksigner verification matched the permanent certificate; no server key material was found in native/Dart resources. Artifact size: 57616957 bytes. SHA-256: `2a9aac39727fa2b6c63c6320b94600d5fd971dd7be561d95eab4dc3f929d1a41`. The public manifest retains V12's original immutable metadata alongside V13 for rollback. Native microphone behavior and Google-account restoration on a physical device remain owner acceptance checks.
