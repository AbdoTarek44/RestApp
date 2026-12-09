# V17 Google Play preparation — 0.17.0+18

Deliver a signed Android App Bundle plus matching APK using the permanent com.increase.maalish signing identity. Do not publish to Play or merge the draft PR.

- In-app report action on saved assistant replies. Explicit one-report consent; only that reply and optional note copied server-side, never an entire conversation. Strict ownership, authenticated admitted Google users, account deletion fences, deduplication and bounded quota. Admin queue/details/close; closing removes private text and note. Account deletion removes report index/quota and recursively removes report bodies. No client Firestore rule broadening.
- First startup adult 18+ self-declaration and clear AI/non-medical/not-emergency limits. This is self-declaration, not verified identity. Keep prior history, Google account, language, preferences and characters.
- Disable Android cloud/device-transfer backups of private local state; disallow cleartext network transport.
- CI generates AAB and APK; official pinned bundletool validates the bundle/config/manifest. Check permanent certificate, API36/min24, non-debuggable package, 16KiB ELF LOAD alignment and APK ZIP offsets. These structural checks do not substitute for Play-generated APK and real device testing.
- Prepare ar/en listings, icon/feature graphic/screenshots, Data safety inventory, Health declaration, age/content questionnaire guidance, reviewer access instructions, support/deletion/privacy links and step-by-step upload instructions.
- Console-dependent steps remain: verified developer identity/business details, Play App Signing certificate fingerprints registered with Firebase after enrollment, Console-required testing/pre-launch report and final content-form confirmation. Do not invent account-specific values or guarantee review approval.
