import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/localization/app_language.dart';
import 'package:maalish_app/widgets/report_reply.dart';
import 'package:maalish_app/features/auth/play_notice_screen.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLanguage.instance.choose('en');
  });
  tearDown(() async {
    await AppLanguage.instance.choose('ar');
  });
  testWidgets(
    'report requires explicit consent and sends only reason note and consent',
    (tester) async {
      Map<String, dynamic>? sent;
      await tester.pumpWidget(
        LanguageScope(
          child: MaterialApp(
            home: Scaffold(
              body: ReportReplyButton(
                conversationId: 'chat',
                messageId: 'm',
                send: (b) async {
                  sent = b;
                },
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('report-m')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('report-submit')))
            .onPressed,
        isNull,
      );
      await tester.enterText(
        find.byKey(const Key('report-note')),
        'Please review',
      );
      await tester.tap(find.byKey(const Key('report-consent')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('report-submit')));
      await tester.tap(find.byKey(const Key('report-submit')));
      await tester.pumpAndSettle();
      expect(sent, {
        'reason': 'other',
        'note': 'Please review',
        'consent': true,
      });
      expect(find.text('Report received'), findsOneWidget);
    },
  );
  testWidgets('failed report stays in app and preserves the note for retry', (
    tester,
  ) async {
    await tester.pumpWidget(
      LanguageScope(
        child: MaterialApp(
          home: Scaffold(
            body: ReportReplyButton(
              conversationId: 'chat',
              messageId: 'm',
              send: (_) async {
                throw Exception('offline');
              },
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('report-m')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('report-note')), 'Saved note');
    await tester.tap(find.byKey(const Key('report-consent')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('report-submit')));
    await tester.tap(find.byKey(const Key('report-submit')));
    await tester.pumpAndSettle();
    expect(find.text('Saved note'), findsOneWidget);
    expect(find.textContaining('Could not send the report.'), findsOneWidget);
  });
  testWidgets(
    'adult and non-medical notice requires affirmative confirmation and persists',
    (tester) async {
      var done = 0;
      await tester.pumpWidget(
        LanguageScope(
          child: MaterialApp(
            home: PlayNoticeScreen(
              onDone: () async {
                done++;
              },
            ),
          ),
        ),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('play-notice-continue')),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('play-notice-continue')))
            .onPressed,
        isNull,
      );
      await tester.tap(find.byKey(const Key('play-notice-consent')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('play-notice-continue')));
      await tester.pumpAndSettle();
      expect(done, 1);
      expect(
        (await SharedPreferences.getInstance()).getBool('play_notice_v17'),
        true,
      );
    },
  );
}
