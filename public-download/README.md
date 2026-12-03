# Public Maalish address

Canonical public download page: https://maalish.pages.dev/
Direct Android download: https://maalish.pages.dev/download/android

This Pages project is a public-only adapter for the existing download site. It preserves the visible Pages origin for page assets, privacy/deletion instructions, download redirects and the APK itself. It does not expose or proxy admin, chat, account mutation or other private API routes. Incoming cookies/authorization are never forwarded; only cache/range headers are passed. HTML canonical/OG URLs are rewritten to the public origin, and file bytes are streamed unchanged. The mobile app's existing API origin and installed APK remain unchanged so installed clients keep working.

Build with `python scripts/build_public_alias.py` from the repository root. Then, after Cloudflare login, deploy from `public-download/` with `wrangler pages deploy dist --project-name maalish --branch main --no-bundle`. The advanced-mode Worker has no imports or package dependencies and Pages handles its edge deployment. Generated dist is ignored. No AI/Firebase credentials are copied into the new Pages project.

The adapter deliberately depends on the existing origin for source assets/APK storage; do not retire the old Worker while either installed clients or this adapter depend on it. The old public page and admin URL still work. V13 and V12 immutable APK routes are both allowlisted. V13 uses the approved permanent Android identity and installs alongside the old preview; synced Google-account history stays in the existing Firebase project. Future APK filenames must be added to the explicit public allowlist when publishing a new version.

Validation: five adapter tests plus all existing 31 server tests pass (36 total). Before sharing, verify the new URL remains in the address bar, canonical metadata uses the new origin, download redirects stay local, resumed ranges work, and the complete APK checksum matches the verified release.
