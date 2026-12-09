import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/features/home/home_screen.dart';
import 'package:maalish_app/features/chat/chat_screen.dart';
import 'package:maalish_app/features/auth/setup_screen.dart';
import 'package:maalish_app/widgets/avatar_face.dart';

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
  testWidgets('Home has one chat entry and no duplicated voice action', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HomeScreen())),
    );
    expect(find.text('فضفض برسالة صوتية'), findsNothing);
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });
  testWidgets('chat composer contains mic and hides diagnostic controls', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: ChatScreen()));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.timer_outlined), findsNothing);
    expect(find.text('تفاصيل الزمن'), findsNothing);
    expect(find.byKey(const Key('voice-record')), findsOneWidget);
    final field = find.ancestor(
      of: find.byKey(const Key('voice-record')),
      matching: find.byType(TextField),
    );
    expect(field, findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
  testWidgets('startup consent keeps optional crash reports independent', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SetupScreen(onDone: () async {})),
    );
    final crash = find.widgetWithText(CheckboxListTile, 'أشارك تقارير الأعطال');
    expect(tester.widget<CheckboxListTile>(crash).value, false);
    await tester.scrollUntilVisible(find.byKey(const Key('setup-accept')),250);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('setup-accept')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(crash,-200);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(crash).value, false);
  });
  testWidgets(
    'original avatar catalog renders without overflow and exports a review sheet',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(620, 1700));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final boundary = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: RepaintBoundary(
                key: boundary,
                child: ColoredBox(
                  color: const Color(0xFFFFF7EA),
                  child: SizedBox(
                    width: 600,
                    height: 1660,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 12,
                      children: avatarChoices
                          .map(
                            (avatar) => SizedBox(
                              width: 184,
                              height: 192,
                              child: Column(
                                children: [
                                  AvatarFace(id: avatar.id, size: 155),
                                  Text(avatar.name),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        for (final avatar in avatarChoices) {
          await precacheImage(ResizeImage(AssetImage('assets/characters/${avatar.id}.png'),width:465),boundary.currentContext!);
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        avatarChoices.map((avatar) => avatar.id).toSet().length,
        avatarChoices.length,
      );
      expect(find.byType(AvatarFace), findsNWidgets(24));
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        final folder = Directory('build/test-artifacts');
        folder.createSync(recursive: true);
        File('${folder.path}/avatars-v15.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
      });
    },
  );
}

