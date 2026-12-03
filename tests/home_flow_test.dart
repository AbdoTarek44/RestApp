import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/features/home/home_screen.dart';
import 'package:maalish_app/features/chat/chat_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('com.llfbandit.record/messages'),
          (call) async => null,
        );
  });
  testWidgets(
    'home forwards text and selected mood; declined disclosure keeps draft',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: HomeScreen())),
      );
      await tester.enterText(find.byKey(const Key('home-draft')), 'كلام مهم');
      await tester.ensureVisible(find.byKey(const Key('home-mood-angry')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-mood-angry')));
      await tester.ensureVisible(find.byKey(const Key('home-start')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('home-start')));
      await tester.pumpAndSettle();
      final chat = tester.widget<ChatScreen>(find.byType(ChatScreen));
      expect(chat.initialText, 'كلام مهم');
      expect(chat.initialMood, 'angry');
      expect(find.text('قبل ما نبدأ نحكي'), findsOneWidget);
      await tester.tap(find.text('أرجع'));
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('home-draft')))
            .controller!
            .text,
        'كلام مهم',
      );
    },
  );
  testWidgets('empty home starts a new chat with no invented mood', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HomeScreen())),
    );
    await tester.ensureVisible(find.byKey(const Key('home-start')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('home-start')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ChatScreen>(find.byType(ChatScreen)).initialMood,
      isNull,
    );
    expect(find.text('حاسس بإيه دلوقتي؟'), findsNothing);
  });
  testWidgets('selected mood bypasses second prompt and text commits once', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local:insights_consent_v12': true,
    });
    var committed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: ChatScreen(
          initialText: 'كلام مهم',
          initialMood: 'angry',
          onInitialCommitted: () => committed++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('حاسس بإيه دلوقتي؟'), findsNothing);
    expect(committed, 1);
    expect(find.text('كلام مهم'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('no selected mood asks only when first message is sent', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'local:insights_consent_v12': true,
    });
    await tester.pumpWidget(
      const MaterialApp(home: ChatScreen(initialText: 'كلام مهم')),
    );
    await tester.pumpAndSettle();
    expect(find.text('حاسس بإيه دلوقتي؟'), findsOneWidget);
    await tester.tap(find.text('أتخطى اختيار الشعور'));
    await tester.pumpAndSettle();
    expect(find.text('حاسس بإيه دلوقتي؟'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
