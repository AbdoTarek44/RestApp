import 'features/auth/play_notice_screen.dart';
import 'localization/app_language.dart';

import 'package:flutter_localizations/flutter_localizations.dart';

import 'dart:ui';
import 'dart:async';

import 'services/notification_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/auth/setup_screen.dart';
import 'features/auth/access_gate.dart';
import 'services/auth_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AuthService.initialize();
  } catch (_) {}
  if (AuthService.ready) {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('purge_firestore_cache') == true) {
      try {
        await FirebaseFirestore.instanceFor(
          app: Firebase.app(),
          databaseId: 'maalish',
        ).clearPersistence();
        await prefs.remove('purge_firestore_cache');
      } catch (_) {
        /* Retry before Firestore starts on the next launch. */
      }
    }
    try {
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        prefs.getBool('crash_reports_enabled') ?? false,
      );
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        FirebaseCrashlytics.instance.recordError(
          details.exception.runtimeType.toString(),
          details.stack,
          fatal: true,
        );
      };
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(
          error.runtimeType.toString(),
          stack,
          fatal: true,
        );
        return true;
      };
    } catch (_) {}
  }
  await AppLanguage.instance.load();
  runApp(LanguageScope(child: const MaalishApp()));
  unawaited(NotificationService.initialize());
}

class MaalishApp extends StatelessWidget {
  const MaalishApp({super.key});

  @override
  Widget build(BuildContext context) {
    AppLanguage.of(context);
    return MaterialApp(
      locale: AppLanguage.instance.locale,
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      title: AppLanguage.instance.code == 'ar' ? 'معلش' : 'Maalish',
      theme: AppTheme.light,
      home: const StartupGate(),
    );
  }
}

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});
  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  Widget? target;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('ui_language_chosen_v16') != true) {
      target = LanguageScreen(onDone: _resolve);
    } else if (prefs.getBool('play_notice_v17') != true) {
      target = PlayNoticeScreen(onDone: _resolve);
    } else if (prefs.getBool('setup_done_v14') != true) {
      target = SetupScreen(onDone: _resolve);
    } else if (AuthService.ready &&
        AuthService().currentUser?.isAnonymous == false) {
      target = const AccessGate();
    } else {
      target = const AuthScreen();
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) =>
      target ??
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
