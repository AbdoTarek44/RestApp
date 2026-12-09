import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/notification_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool push = false, crashes = false, busy = false, loaded = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance(),
        enabled = await NotificationService.enabled();
    if (mounted)
      setState(() {
        push = enabled;
        crashes = prefs.getBool('crash_reports_enabled') ?? false;
        loaded = true;
      });
  }

  Future<void> changePush(bool value) async {
    setState(() => busy = true);
    try {
      await NotificationService.setEnabled(value);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('راجع إذن الإشعارات والاتصال من إعدادات الجهاز.'),
          ),
        );
    }
    await load();
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('إعدادات التطبيق')),
      body: !loaded
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              children: [
                SwitchListTile(
                  value: push,
                  onChanged: busy ? null : changePush,
                  title: const Text('الإشعارات'),
                  subtitle: const Text(
                    'تذكير عام في المساء ورسائل الإدارة. إيقاف الاختيار يوقف النوعين.',
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.notifications_outlined),
                  title: const Text('إعدادات إشعارات الجهاز'),
                  onTap: NotificationService.openSettings,
                ),
                ListTile(
                  leading: const Icon(Icons.mic_none_rounded),
                  title: const Text('إذن الميكروفون'),
                  subtitle: const Text(
                    'غيّر السماح بالتسجيل من أذونات التطبيق.',
                  ),
                  onTap: () async {
                    try {
                      await const MethodChannel('maalish/notifications')
                          .invokeMethod<void>('appSettings');
                    } catch (_) {}
                  },
                ),
                SwitchListTile(
                  value: crashes,
                  title: const Text('تقارير الأعطال'),
                  subtitle: const Text(
                    'اختياري: معلومات تقنية بدون نصوص الفضفضات أو الذكريات أو الإيميل.',
                  ),
                  onChanged: (value) async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('crash_reports_enabled', value);
                    try {
                      await FirebaseCrashlytics.instance
                          .setCrashlyticsCollectionEnabled(value);
                    } catch (_) {}
                    if (mounted) setState(() => crashes = value);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.privacy_tip_outlined),
                  title: const Text('سياسة الاستخدام والخصوصية'),
                  onTap: NotificationService.openPrivacy,
                ),
              ],
            ),
    ),
  );
}
