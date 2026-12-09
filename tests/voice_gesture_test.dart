import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:record/record.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:maalish_app/widgets/voice_composer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'release during delayed permission never starts hidden recording',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local:voice_disclosure_v13': true,
      });
      final permission = Completer<bool>();
      var starts = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('com.llfbandit.record/messages'),
            (call) async {
              if (call.method == 'hasPermission') return permission.future;
              if (call.method == 'start') starts++;
              return null;
            },
          );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VoiceComposer(
              enabled: true,
              authorize: () async => true,
              onSend: (id, path, duration) async {},
              onRecording: (_) {},
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('voice-record'))),
      );
      await tester.pump();
      await gesture.up();
      permission.complete(true);
      await tester.pumpAndSettle();
      expect(starts, 0);
      expect(find.byKey(const Key('voice-record')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'release after native start was requested cancels late recorder',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local:voice_disclosure_v13': true,
      });
      final fake = FakeRecorder(delayed: true),
          previous = RecordPlatform.instance;
      RecordPlatform.instance = fake;
      addTearDown(() => RecordPlatform.instance = previous);
      final directory = Directory.systemTemp.createTempSync(
        'maalish-voice-test',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final oldPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = FakePaths(directory.path);
      addTearDown(() => PathProviderPlatform.instance = oldPaths);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => directory.path,
          );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VoiceComposer(
              enabled: true,
              authorize: () async => true,
              onSend: (id, path, duration) async {},
              onRecording: (_) {},
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('voice-record'))),
      );
      await advanceRecorder(tester, fake);
      await gesture.up();
      fake.started.complete();
      await tester.pumpAndSettle();
      expect(fake.cancels, 1);
      expect(find.textContaining('تسجيل…'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'slide up locks recording, release keeps it active, cancel stops',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local:voice_disclosure_v13': true,
      });
      final fake = FakeRecorder(), previous = RecordPlatform.instance;
      RecordPlatform.instance = fake;
      addTearDown(() => RecordPlatform.instance = previous);
      final directory = Directory.systemTemp.createTempSync(
        'maalish-voice-test',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final oldPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = FakePaths(directory.path);
      addTearDown(() => PathProviderPlatform.instance = oldPaths);
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (call) async => directory.path,
          );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: VoiceComposer(
                enabled: true,
                authorize: () async => true,
                onSend: (id, path, duration) async {},
                onRecording: (_) {},
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('voice-record'))),
      );
      await advanceRecorder(tester, fake);
      await gesture.moveBy(const Offset(0, -80));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(find.textContaining('التسجيل مقفول'), findsOneWidget);
      expect(fake.stops, 0);
      await tester.tap(find.text('إلغاء'));
      await tester.pumpAndSettle();
      expect(fake.stops, 1);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'native stop error cancels recorder and clears recording indicator',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local:voice_disclosure_v13': true,
      });
      final fake = FakeRecorder(failStop: true),
          previous = RecordPlatform.instance;
      RecordPlatform.instance = fake;
      addTearDown(() => RecordPlatform.instance = previous);
      final directory = Directory.systemTemp.createTempSync(
        'maalish-voice-test',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final oldPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = FakePaths(directory.path);
      addTearDown(() => PathProviderPlatform.instance = oldPaths);
      final indicators = <bool>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: VoiceComposer(
                enabled: true,
                authorize: () async => true,
                onSend: (id, path, duration) async {},
                onRecording: indicators.add,
              ),
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('voice-record'))),
      );
      await advanceRecorder(tester, fake);
      await gesture.up();
      await tester.pumpAndSettle();
      expect(fake.stops, 1);
      expect(fake.cancels, 1);
      expect(indicators, [true, false]);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
  testWidgets(
    'release sends real recorded draft exactly once without preview confirmation',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local:voice_disclosure_v13': true,
      });
      final fake = FakeRecorder(returnPath: true),
          previous = RecordPlatform.instance;
      RecordPlatform.instance = fake;
      addTearDown(() => RecordPlatform.instance = previous);
      final directory = Directory.systemTemp.createTempSync(
        'maalish-voice-release',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final oldPaths = PathProviderPlatform.instance;
      PathProviderPlatform.instance = FakePaths(directory.path);
      addTearDown(() => PathProviderPlatform.instance = oldPaths);
      var sent = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VoiceComposer(
              enabled: true,
              authorize: () async => true,
              onSend: (id, path, duration) async {
                sent++;
                expect(duration, greaterThanOrEqualTo(500));
              },
              onRecording: (_) {},
            ),
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.byKey(const Key('voice-record'))),
      );
      await advanceRecorder(tester, fake);
      await tester.runAsync(
        () async => Future<void>.delayed(const Duration(milliseconds: 600)),
      );
      await gesture.up();
      await tester.pumpAndSettle();
      expect(fake.stops, 1);
      expect(sent, 1);
      expect(find.text('إرسال الفويس'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}

class FakeRecorder extends RecordPlatform {
  final bool delayed, failStop, returnPath;
  FakeRecorder({
    this.delayed = false,
    this.failStop = false,
    this.returnPath = false,
  });
  final started = Completer<void>();
  int starts = 0, stops = 0, cancels = 0;
  String? recordedPath;
  @override
  Future<void> create(String id) async {}
  @override
  Future<bool> hasPermission(String id, {bool request = true}) async => true;
  @override
  Future<void> start(
    String id,
    RecordConfig config, {
    required String path,
  }) async {
    starts++;
    recordedPath = path;
    if (delayed) await started.future;
  }

  @override
  Future<String?> stop(String id) async {
    stops++;
    if (failStop) throw StateError('Native stop failed');
    if (returnPath) {
      File(recordedPath!).writeAsBytesSync([1, 2, 3]);
      return recordedPath;
    }
    return null;
  }

  @override
  Future<void> cancel(String id) async {
    cancels++;
  }

  @override
  Future<void> dispose(String id) async {}
  @override
  Stream<RecordState> onStateChanged(String id) => const Stream.empty();
  @override
  void setOnConfigChanged(String id, void Function(RecordConfig)? handler) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakePaths extends PathProviderPlatform {
  final String directory;
  FakePaths(this.directory);
  @override
  Future<String?> getApplicationSupportPath() async => directory;
}

Future<void> advanceRecorder(WidgetTester tester, FakeRecorder fake) async {
  for (var i = 0; i < 100 && fake.starts == 0; i++) {
    await tester.pump();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
  }
  await tester.pump();
  expect(
    fake.starts,
    1,
    reason: find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .join(' | '),
  );
}
