# V16 — bilingual interface, release candidate

Version 0.16.0+17; permanent com.increase.maalish package and existing signing identity.

- First launch after installation or upgrade asks for Arabic or English. Store the choice locally; Settings > App language can change it without signing out or losing chats.
- Material interface and app-owned copy follow the selected locale and RTL/LTR direction. Character names, mood labels, permissions, privacy, invitations, chat controls and story-card copy have English UI equivalents.
- User names, messages, saved summaries, memories and admin announcements stay verbatim. No conversation translation or AI-provider change. Existing Arabic domain values used by analytics and reward rules remain stable.
- Remove the long reward-qualification explanation from the collection footer; existing conditions, progress and server-side eligibility stay active.
- Existing public character promotion stays removed. Replace the download at the same public URL after verifying the signed APK.

Validation: Flutter analyzer; existing voice/history/asset regressions; persisted language, live switch, native conversation text and English phone-screen layouts. Android signing/package/version/Firebase and public download SHA256 checks are required before delivery. Physical-device install and OS permission dialogs remain owner acceptance.
