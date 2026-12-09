# Play signing and existing installs

The AAB and website APK are signed with the existing permanent com.increase.maalish certificate:
SHA-1: 86fd16acf0f509f5103ca2c955cd916cdb75e209
SHA-256: 979caa48b4b261837eff5e250c2509f9ba1155e2aabe9b666df53149f428d884

upload-certificate.pem is public certificate material only. No private key, keystore password, API key or provider-wrapping key is included in the delivery.

Prefer importing the CURRENT app signing key when enrolling in Play App Signing, because the app already has direct APK installs and the website remains a distribution channel. Select the existing-key/PEPK option shown by Console. Download the official PEPK tool and the encryption material/instructions supplied by that account. Run the export using the privately retained keystore; upload only the encrypted export to the intended Google Play app. The account-specific encryption material and enrollment cannot be prepared before Console activation. Do not send the raw keystore or password to reviewers, public pages or the delivery zip.

After enrollment verify the App signing certificate, not only the Upload certificate. Preserve every existing Firebase SHA registration; add any additional Play signing fingerprints shown. Run Google sign-in from the actual Play internal-test install. If Google generates a different app signing key instead of importing ours, Play and website APK updates may no longer install over one another without a signature-compatible transition. Do not silently adopt that option or tell users to uninstall unsynchronized chats.

Google may request proof of ownership of the package previously distributed outside Play. The signed app and public certificate are ready; perform the account-specific proof flow displayed in Console. This is a publishing-account action rather than a code change.

Official instructions:
https://developer.android.com/studio/publish/app-signing
https://support.google.com/googleplay/android-developer/answer/9842756
