import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/localization/app_language.dart';
import 'package:maalish_app/features/home/home_screen.dart';
import 'package:maalish_app/features/auth/auth_screen.dart';
import 'package:maalish_app/features/auth/setup_screen.dart';
import 'package:maalish_app/features/profile/settings_screen.dart';
import 'package:maalish_app/features/profile/profile_screen.dart';
import 'package:maalish_app/services/insights_service.dart';
import 'package:maalish_app/core/theme/app_theme.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await AppLanguage.instance.choose('en');
  });
  tearDown(() async {
    await AppLanguage.instance.choose('ar');
  });
  testWidgets(
    'English entry screens fit a phone and settings can switch language',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Future<void> show(Widget screen) async {
        await tester.pumpWidget(
          LanguageScope(
            child: MaterialApp(
              theme: AppTheme.light,
              locale: const Locale('en'),
              supportedLocales: const [Locale('ar'), Locale('en')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: screen,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }

      await show(const Scaffold(body: HomeScreen()));
      await tester.scrollUntilVisible(
        find.byKey(const Key('home-start')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Start a chat'), findsOneWidget);
      await show(const AuthScreen());
      expect(find.text('Continue with Google'), findsOneWidget);
      await show(SetupScreen(onDone: () async {}));
      expect(find.text('Before we start talking'), findsOneWidget);
      await show(const Scaffold(body: ProfileScreen()));
      await tester.scrollUntilVisible(
        find.byType(SegmentedButton<String>),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      await show(const SettingsScreen());
      expect(find.text('App language'), findsOneWidget);
      await tester.tap(find.text('App language'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('language-ar')));
      await tester.pumpAndSettle();
      expect(AppLanguage.instance.code, 'ar');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'first-chat privacy disclosure follows the selected interface language',
    (tester) async {
      await tester.pumpWidget(
        LanguageScope(
          child: MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  key: const Key('disclosure'),
                  onPressed: () => InsightsService().requireDisclosure(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('disclosure')));
      await tester.pumpAndSettle();
      expect(find.text('Before we start talking'), findsOneWidget);
      expect(find.text('Agree and continue'), findsOneWidget);
      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
