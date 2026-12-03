# Maalish V14 — accepted package

User approved implementation of the preceding summary plus admission controls and invite requests. Existing data are test data and may be erased if needed; do not erase merely to simplify implementation. Preserve the permanent Android package/signing/Firebase identity from V13. Publish a single signed update only after integration checks.

## Mobile

- Microphone sits in the chat composer. Hold records; release immediately commits/sends once. Upward slide locks; locked recording offers explicit send/cancel. Background interruption stops into a recoverable draft, never auto-sends. Remove Home voice CTA, diagnostic timing button, elapsed reply timer and diagnostic retry action. Keep a simple reply status and explicit failed-message retry.
- First startup presents service/voice disclosure, optional notification choice and separate optional crash-report choice. Request native mic/notification permissions there; denial does not prevent text use. Keep choices reversible in a dedicated settings screen; no duplicated activation controls on the Profile landing. Crash reports are not silently enabled by accepting terms. Existing users receive the new setup once. No new guest sign-in; existing guests can link Google without deleting data.
- Original cartoon avatar choices, persisted per account, editable from Profile. Share an explicit story card of avatar + chosen generic phrase + optional invite/download link through Android share sheet, never private conversation text or email automatically.

## Registration / invitations

- Google sign-in precedes admission. A Firebase identity alone does not grant app data/API access. Existing admitted users keep access when registration closes. Admin stays protected. Migrate pre-cutover Google users through verified live Auth creation metadata.
- Admin mode: open, invite-only, or closed/waitlist. Optional end time/member cap transitions open registration to invite-only, configured from dashboard; defaults remain open with no automatic limit until the owner chooses one.
- Per-user invite allowance can be set/increased/removed; issued codes can be revoked. Admin can generate codes with use limit, expiry and optional target account. Redemption is atomic/idempotent and fences mode/code/quota/account changes. Codes are cryptographically random; failed attempts rate-limited. New default allowance: 3, editable.
- Signed-in non-members can request an invitation with a short optional message. Verified Google email/UID identify the request. Admin can approve/decline and copy a resulting targeted code; requester can check the decision in-app. No actual outbound email/message is sent automatically during development.
- Server-only membership/invitation/config/request documents. Firestore owner rules and private APIs enforce admission after staged rollout; do not enforce before the new APK is ready. No anonymous data migration by impersonation.

## Dashboard / service

- Admission mode, optional thresholds, user allowances, issue/revoke/list codes, invitation requests and audit trail.
- Provider/model/key can be configured and tested privately from admin. Supported providers are fixed trusted hosts (OpenAI/Gemini), not arbitrary URLs. Credentials encrypted at rest with a Worker secret key; never returned by read APIs, logged, embedded in APK or public assets. Test before activation; retain an audited rollback revision. Preserve existing response/schema/safety/context behavior.
- Analytics distinguish download-link requests from actual reported first launches. No claim of unique successful downloads from HTTP request counts. Foreground-use heartbeats are bounded, idempotent, have no message content, and pause in background. Show sessions, active users, total/average time, retention cohorts where data exist, operational health/errors and existing topic/mood summaries. New metrics start at rollout; no fabricated historical data.
- Full privacy page updated accurately; admin never receives private conversation text/voice. Public Pages adapter still exposes only explicit public paths.

## Acceptance

Tests: release-send exactly once, locked/cancel/background/permission/start races; no user diagnostics/duplicate CTA; setup choices/denial/upgrade; avatar persistence and explicit share; admission bypass/owner isolation/mode and last-slot races/code expiry/revoke/quotas/idempotency/request ownership/admin authorization; credential masking/encryption/test-activation/rollback; analytics dedupe/bounds/no background inflation; old chat/safety/notifications/download regressions. Build signed Android update with unchanged permanent cert; verify APK, live synthetic cleanup and public download hash/ranges. Physical-phone acceptance is at the end.

## Delivery evidence

See RELEASE.md for exact artifact hash, signing and validation. Local browser validation uses synthetic fixtures; real-phone gesture/permission/share acceptance remains with the owner. No production user data was erased.
