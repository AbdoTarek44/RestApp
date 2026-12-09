# Maalish Play delivery sources

Prepared for 0.17.0+18. The delivered offline zip is under workspace outputs/Maalish-Google-Play-v17.zip, not source control. Do not include private signing/provider credentials.

Listings and content answers are plain UTF-8 files. Capture scripts use real app widgets and synthetic sample conversations, never production users. Font files in fonts/ are capture tools under the included SIL OFL licenses and are not packaged into the app. MaterialIcons is loaded from Flutter's normal test asset bundle. Rendering substitutes readable Noto fonts for Flutter test's Ahem placeholders, preserving actual widget content/layout; final phone/Play screenshots may differ in platform fonts/system bars.

To reproduce graphics, install requirements.txt in an isolated Python environment, then run:
python play-store/create_graphics.py /absolute/output/graphics

To reproduce screenshots after reconstructing/configuring the Flutter app, copy capture_store_test.dart into generated app/test/store_capture_test.dart. Set MAALISH_REPO to the absolute repository root and MAALISH_STORE_OUTPUT to the desired screenshot directory. Run flutter test test/store_capture_test.dart from generated app/. Remove that generated test file after capture; it is intentionally outside the normal tests/ suite and requires these variables. Exported screenshot PNGs must be converted to RGB (no alpha) for Play; the 512px icon uses RGBA.

The signed build workflow runs scripts/verify_play_bundle.py with pinned official bundletool and uploads AAB, APK, verification JSON and signing certificate. See UPLOAD-CHECKLIST.md for Console-dependent steps.
