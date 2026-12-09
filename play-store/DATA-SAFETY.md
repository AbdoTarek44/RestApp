# Data safety inventory and prepared form answers

Version: 0.17.0+18. This describes actual app/server behavior, including Firebase Auth/Firestore/FCM/Crashlytics, Cloudflare and the currently configured external AI API. No Firebase Analytics SDK is included. Do not submit “no data collected”.

## Initial answers
- Does the app collect or share user data? YES.
- Is all collected user data encrypted in transit? YES, production transport is HTTPS/TLS. This is not end-to-end encryption.
- Can users create accounts? YES — Google sign-in / Firebase Authentication.
- Account deletion URL: https://maalish.pages.dev/delete-account .
- In-app deletion: Me & Maalish > Delete account and data; Google reauthentication may be needed.
- Data deletion without deleting account: users can delete individual conversations and separately edit/delete saved memories. Web deletion page also accepts verified requests.
- Does the app use data for advertising? NO. No ads/Advertising ID permission in this build.
- Does the app sell personal data? No implemented sale/export/advertising flow exists in this build. The owner must not adopt a new data-sale use without changing disclosures and declarations.

## Types and purpose

| Play data type | Collected | Required/optional | Purpose and actual behavior |
|---|---|---|---|
| Personal info: name | Yes | Required for Google account profile received by Auth; nickname optional | Account management, app functionality |
| Personal info: email | Yes | Required for Google sign-in | Account management, owner/admin user list; not included in chat AI requests |
| Personal info: user IDs | Yes | Required | Auth, private storage ownership, account deletion, admission, analytics, abuse prevention |
| Messages: other in-app messages | Yes | Required for core chat; message submission is user-initiated | Private user/AI text, account sync and reply generation. Not ephemeral: saved until deletion |
| Audio: voice/sound recordings | Yes | Optional | Voice recording, private playback/storage, external transcription. Stored until chat/account deletion |
| Health and fitness: health info | Yes | Required processing for wellness chat after consent; explicit feeling/outcome selection optional | Emotional disclosures, inferred broad topics and optional before/after feelings. Not diagnosis/clinical measurements |
| App activity: app interactions | Yes | Required after admission/disclosure | Foreground sessions/duration, features/character selection, cosmetic progress, aggregated product analytics |
| App activity: other user-generated content | Yes | Required chat summaries; optional saved memories and report notes | Optional saved memory, summaries and report notes; user selects content/features |
| App info/performance: crash logs | Yes | Optional, OFF by default | Firebase Crashlytics crash reporting |
| App info/performance: diagnostics / other performance data | Yes | Backend operational timing/errors required; device crash diagnostics optional | Reliability, debugging, rate limiting, token/request metrics; no chat content attached to operational logs |
| Device or other IDs | Yes | Usage install/session identifiers required; FCM/crash identifiers optional with feature | Account-linked random install/session IDs, push tokens, SDK identifiers |

Not intentionally collected: precise/approximate location, contacts, address book, phone number input, payment/card data, files/documents, user-uploaded photos/videos, browsing/search history. Network providers see IP addresses as part of request delivery/security; app does not infer or store a geographic location from IP. Do not invent precise-location collection.

## Sharing choices
External AI receives the chat context / optional saved memory and audio for replies/transcription. This is disclosed before use. No email or Firebase UID is deliberately included in the AI prompt.
A conservative declaration for the external AI transfer is “Shared: Yes” for messages, audio, and health-related/user-generated content used as context; purpose app functionality. User-controlled character sharing also opens the system share sheet. No automatic conversation sharing.
Google/Cloudflare handle infrastructure/auth/push/diagnostics as service providers. Google permits service-provider and user-initiated transfer exceptions in the definition of sharing. The owner may apply an exception only after confirming the actual provider contract/configuration; do not silently change to “no sharing” or claim data never leaves the app. Other collected fields are not shared for advertising or sold by this build.

## Reports and deletion
Report submission is optional and requires separate affirmative consent. Server validates the selected saved assistant reply belongs to the reporting account. Only the reply plus note and UID reach the allowlisted admin review page. Other conversation messages are not copied. Closing a report deletes its copied reply and note; minimal status/reason/UID remains until account deletion. Account deletion removes queue/quota/individual reports and private content; aggregate counts and minimal administration/security records can remain. There is no automated emergency response.
Private local Android state is excluded from Android cloud/device-transfer backups. Infrastructure vendor retention/backups may apply independently; do not promise instantaneous removal from every vendor backup.

## Evidence
Auth/profile/Firestore/FCM/Crashlytics implementations; versioned setup and privacy disclosures; content-reports.js / report_reply.dart; release merged manifest and native verification JSON. Reconfirm form answers if changing the dashboard's AI provider, SDKs, ads, monetization, retention or analytics.
Reference inventory is not a Play CSV-import template; Console's live questions and current schema govern submission.
