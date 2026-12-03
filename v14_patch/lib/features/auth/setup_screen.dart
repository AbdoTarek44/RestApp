import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/maalish_face.dart';

class SetupScreen extends StatefulWidget {
  final Future<void> Function() onDone;
  const SetupScreen({super.key, required this.onDone});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  bool accepted = false, notifications = true, crashes = false, busy = false;
  Future<void> complete() async {
    if (!accepted || busy) return;
    setState(() => busy = true);
    final prefs = await SharedPreferences.getInstance();
    try {
      final recorder = AudioRecorder();
      try {
        await recorder.hasPermission();
      } catch (_) {
      } finally {
        await recorder.dispose();
      }
      var pushAllowed = false;
      if (AuthService.ready) {
        if (notifications) {
          try {
            final permission = await FirebaseMessaging.instance
                .requestPermission();
            pushAllowed =
                permission.authorizationStatus ==
                    AuthorizationStatus.authorized ||
                permission.authorizationStatus ==
                    AuthorizationStatus.provisional;
          } catch (_) {}
        }
        try {
          await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
            crashes,
          );
        } catch (_) {}
      }
      await prefs.setBool('setup_push_v14', pushAllowed);
      await prefs.setBool('crash_reports_enabled', crashes);
      await prefs.setBool('push_onboarding_seen_v11', true);
      await prefs.setBool('setup_done_v14', true);
      if (mounted) await widget.onDone();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Center(
              child: MaalishFace(expression: 'comforting', size: 100),
            ),
            const SizedBox(height: 20),
            Text(
              'قبل ما نبدأ نحكي',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const SizedBox(height: 12),
            const Text(
              'معلش مساحة للكلام براحتك، تابع لشركة Increase. الدخول بحساب Google عشان تقدر ترجع لفضفضاتك.',
            ),
            const SizedBox(height: 18),
            const Text(
              'رسائلك والصوت بيتعالجوا عبر خدمات ذكاء اصطناعي خارجية للرد عليك، وبيتحفظوا بصورة خاصة في حسابك. الفويس بيفضل رسالة صوتية، وبيُحفظ تفريغه داخليًا لفهم الكلام. حذف الفضفضة أو الحساب بيحذف تسجيلاتها كمان.',
            ),
            const SizedBox(height: 12),
            const Text(
              'ضمن تشغيل الخدمة بنسجّل تصنيفات عامة للمواضيع، وشعورك وتقييم النهاية لو اخترتهم، ومؤشرات تقنية ومدة الاستخدام في الواجهة. الإدارة بتشوف تحليلات مجمّعة، مش نصوص كلامك. التصنيفات والتقييمات مش تشخيصًا أو قياسًا طبيًا.',
            ),
            const SizedBox(height: 12),
            const Text(
              'الميكروفون للتسجيل فقط. اسمح به دلوقتي لو هتستخدم الفويس؛ لو رفضت تقدر تكمّل بالكتابة. الإشعارات وتقارير الأعطال اختيارات مستقلة وتقدر تغيّرهم من الإعدادات.',
            ),
            CheckboxListTile(
              value: notifications,
              onChanged: busy
                  ? null
                  : (value) => setState(() => notifications = value ?? false),
              title: const Text('اسمح بإشعارات معلش'),
              subtitle: const Text(
                'تذكير عام بليل ورسائل الإدارة؛ تقدر توقفها بعدين.',
              ),
            ),
            CheckboxListTile(
              value: crashes,
              onChanged: busy
                  ? null
                  : (value) => setState(() => crashes = value ?? false),
              title: const Text('أشارك تقارير الأعطال'),
              subtitle: const Text(
                'اختياري: بيانات تقنية بدون رسائلك أو ذكرياتك أو إيميلك.',
              ),
            ),
            TextButton(
              onPressed: NotificationService.openPrivacy,
              child: const Text('اقرأ سياسة الاستخدام والخصوصية'),
            ),
            CheckboxListTile(
              key: const Key('setup-accept'),
              value: accepted,
              onChanged: busy
                  ? null
                  : (value) => setState(() => accepted = value ?? false),
              title: const Text('قرأت وفهمت بيانات الخدمة وسياسة الاستخدام'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: !accepted || busy ? null : complete,
              child: Text(busy ? 'بنجهّز اختياراتك…' : 'موافق، يلا نبدأ'),
            ),
          ],
        ),
      ),
    ),
  );
}
