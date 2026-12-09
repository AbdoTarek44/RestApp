import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/localization/app_language.dart';
import 'package:maalish_app/localization/english_ui.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLanguage.instance.load();
  });
  tearDown(() async {
    await AppLanguage.instance.choose('ar');
  });
  test('language persists and only supported locales are accepted', () async {
    await AppLanguage.instance.choose('en');
    await AppLanguage.instance.load();
    expect(AppLanguage.instance.code, 'en');
    expect(
      (await SharedPreferences.getInstance()).getBool('ui_language_chosen_v16'),
      true,
    );
    await expectLater(AppLanguage.instance.choose('xx'), throwsArgumentError);
  });
  testWidgets(
    'interface language and direction update without changing conversation text',
    (tester) async {
      await tester.pumpWidget(
        LanguageScope(
          child: Builder(
            builder: (context) => MaterialApp(
              home: Directionality(
                textDirection: uiDirection(context),
                child: const Column(
                  children: [
                    UiText('ابدأ فضفضة'),
                    Text('ابدأ فضفضة', key: Key('private-message')),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('ابدأ فضفضة'), findsNWidgets(2));
      await AppLanguage.instance.choose('en');
      await tester.pumpAndSettle();
      expect(find.text('Start a chat'), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('private-message'))).data,
        'ابدأ فضفضة',
      );
      expect(
        Directionality.of(tester.element(find.text('Start a chat'))),
        TextDirection.ltr,
      );
    },
  );
  test('reward and service UI messages have English translations', () {
    expect(englishUi('إنهاء 3 فضفضة'), 'Complete 3 chats');
    expect(englishUi('شخصيتي ومجموعتي'), 'My character collection');
  });
}
