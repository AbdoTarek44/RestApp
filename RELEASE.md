# V13 package — 3 December 2026

Home drafts now start the chat once, selected Home mood bypasses the repeated prompt, and microphone messages stay playable voice bubbles with hold/release, upward lock, cancel and preview/send. Private audio and internal ASR transcripts are owner scoped; deletion fences prevent resurrection. Replies stream visible text before structured metadata and only completed responses enter history.

The previous preview signing cache was no longer available. The owner approved a new permanent `com.increase.maalish` install alongside the old preview, in the same Firebase project. Register with the same Google account to restore synced conversations; guest/unsynced local data do not migrate automatically. Do not uninstall the previous app during verification. Permanent signing is backed up locally and in GitHub Actions secrets, with certificate verification on every build.

Local validation: 14 Flutter tests, 46 Worker tests, Firebase rules compilation, 29 live legacy conversation security checks, and live private audio upload/ASR/retry/playback/schema/deletion checks passed. Two synthetic streamed chat requests displayed first text at 4.616/5.008 seconds and completed at 6.531/6.466 seconds. These are service checks, not device timing guarantees or physical microphone tests. Build/artifact/public-download verification is recorded in the delivery notes after completion. See [V13 behavior and API](V13-PACKAGE.md).

# Public download page — 2 December 2026

The public origin now serves the branded Maalish download page. The download is the same signed V12 APK, streamed from immutable Cloudflare KV chunks with resume support and a public SHA-256. It continues to use the active OpenAI backend without an Android rebuild. `/admin`, privacy, account deletion and all app API routes remain in place. 31 Worker tests and live full-file/range/hash checks pass. The original pre-publication/store-signing limitations below still apply; this is direct APK distribution, not a Play Store release.

# Reply-provider update — 2 December 2026

The existing V12 APK can keep running unchanged. Its Cloudflare `/chat` contract now uses OpenAI Responses API with `gpt-6.1-terra`, strict schema and `store:false`. Auth, private transcripts, summaries, memory, aggregate classifications and notifications remain unchanged. The full public privacy policy names OpenAI for reply processing; no new provider branding is added to the mobile short notice. See [Worker setup and validation](cloudflare-worker/README.md). 25 Worker tests pass; synthetic OpenAI Arabic/continuation/safety requests pass. Deployment and final live Firebase smoke verification are recorded separately in the task state.

## Maalish V12 pre-publication candidate

Version 0.12.0+13 displays «معلش» with an adaptive smiling-speech-bubble launcher icon, density-specific legacy icons and 1024px artwork. Profile shows the supplied unchanged Increase logo and ownership/copyright. The existing preview package and development signing are retained so this APK updates «معلش تجربة» without removing data; the visible rename is not a production-signing migration.

## Application and service data

Google/guest Firebase authentication, account-scoped private conversation transcripts, reopen/resume, offline outbox and editable optional memory remain available. Short complete conversation contexts defer unnecessary summaries to reduce generation latency while retaining safety metadata. Three synthetic comparisons were 1.01–1.29s compact vs 3.41–8.32s baseline; this small provider sample is not a device latency guarantee.

V12 removes the separate session-analytics toggle. Before the first V12 chat, a versioned affirmative service disclosure explains external AI processing and fixed topic/mood/end-rating records associated with account IDs for erasure and unique counts. Only acceptance enables new V12 classification events. Dismiss/back is not acceptance, old opt-ins are not silently migrated, mood/end selections remain skippable and private old chats are not backfilled. The admin receives aggregates, never transcript/title/raw mood rows. Account erasure purges session records; server consent checks and atomic version preconditions remain enforced, including older clients. The short Profile privacy paragraph uses generic external-AI wording; the public full policy accurately identifies processing providers and company ownership.

## Notifications and administration

FCM notifications are optional and ask once on first authenticated home launch; an already-enabled installation is not prompted again. SDK auto-init defaults disabled; token refresh, account changes, logout, opt-out and account deletion manage registrations. Native foreground notifications and the FCM background payload use a private lockscreen channel. The owner confirmed dashboard notification receipt on a real phone.

The protected RTL admin composer supports preview plus explicit confirmation for all opted-in devices or one account. Atomic campaign claims prevent repeat sends. Unknown outcomes are not retried; Google acceptance does not prove delivery/read. The agent did not send real test notifications.

Hourly UTC Cloudflare Cron schedules generic reminders using only coarse chat-use hours and timezone. The preferred evening hour is 18:00–23:00 local, default 20:00. Recent activity within two hours and inactivity over thirty days suppress reminders. Atomic per-account rolling-24-hour claims prevent duplicates, including uncertain sends; current device/account status is checked again before send. Admin-confirmed campaigns can be sent at any time independently. Settings retain opt-out for both kinds.

The admin dashboard includes account/email management, settings, audit, operational latency/token metrics, 7/30/90/custom ranges, aggregate topic/mood ranks with unique accounts, before/after matrix, and CSV export. The positive end-rating denominator excludes unfinished/skipped ratings and is not a clinical measurement. A 10,000-session cap is disclosed; metrics represent recorded sessions, not every install.

## Verification and release boundary

22 Worker tests pass, including authorization, consent/version races, field redaction, fixed code validation, owner isolation, idempotency, reminder timing/timezones, opt-out and uncertain-send behavior. Live versioned-policy acknowledgment, aggregate reads, private-read denial, idempotent events, cleanup and account erasure pass. FCM validate_only and reminder dry-run pass without actual notification sends. Branding pipeline checks XML/assets and unchanged Increase artwork. Flutter analysis and four conversation persistence/resumption tests pass; verify final artifact checksum, manifest/native Firebase ID and registered preview signing certificate before delivery.

Crashlytics remains opt-in and adds technical type/stack information, not chat content. Receipt of a controlled physical-device crash report remains unverified. No Play publication is performed. A protected release key, Play App Signing fingerprints, production package/AAB decision, listing/data-safety/health-app declarations and policy review remain before broad store publication. Existing Firestore prototype rules require independent review before broad distribution. Keep the PR draft/unmerged pending device feedback.

Runtime secrets GEMINI_API_KEY and GOOGLE_OPERATIONS_CREDENTIALS belong only in Cloudflare secrets/private work files. Never commit or package them. Public Firebase identifiers are not server credentials. Edit admin assets then run scripts/build_admin_assets.py. Native branding is generated by scripts/configure_branding.py with no extra build-time package dependency.
