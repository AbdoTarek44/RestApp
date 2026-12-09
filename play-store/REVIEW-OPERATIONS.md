# Release and report operations

- Review Dashboard > Reply reports at least once each business day. Reports are not an emergency service; do not promise immediate human monitoring.
- Open the selected report only. The list contains metadata; detail reveals only the user-consented assistant reply and note, never the full chat.
- Use existing provider/model settings and versioned safety contract to investigate recurring unsafe output. Reproduce using synthetic text, update appropriate filtering/prompt controls in source if needed, run safety tests, and ship the correction. Do not copy private reports into public issues, analytics or LLM prompts automatically.
- Close as reviewed or dismissed after action. Closing deletes copied report text and note. Audit retains action/target ID. User account deletion purges report queue/quota and private reports.
- Check notifications, admitted users, latency/errors and Crashlytics if users opted in. No crash telemetry content should contain chats or emails.
- Keep registration open and maintain reviewer access until review finishes. Do not change provider/mode or disable access during an active review.
- First production launch: internal test, applicable closed test, production access, review, staged rollout, monitor and pause if sign-in/voice/data deletion regressions occur.
- Keep durable signing keystore and provider wrapping key in private backups; neither is included in the store zip. Do not rotate either.
- This release does not create a public social feed, advertising channel, medical device or emergency response service.
