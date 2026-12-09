import 'package:maalish_app/localization/app_language.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../services/app_api.dart';
import '../../services/auth_service.dart';
import '../../services/insights_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/usage_tracker.dart';
import '../home/home_shell.dart';
import '../profile/avatar_screen.dart';
import 'auth_screen.dart';

class AccessGate extends StatefulWidget {
  final bool requestOnOpen;
  const AccessGate({super.key, this.requestOnOpen = false});
  @override
  State<AccessGate> createState() => _AccessGateState();
}

class _AccessGateState extends State<AccessGate> {
  final api = AppApi(),
      code = TextEditingController(),
      message = TextEditingController();
  bool busy = true, allowed = false;
  String? error;
  Map<String, dynamic>? state;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    code.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> bind() async {
    final uid = AuthService().currentUser!.uid,
        prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_mode', false);
    if (prefs.getBool('$uid:setup_bound_v14') != true) {
      await prefs.setBool('$uid:voice_disclosure_v13', true);
      await InsightsService().setEnabled(true);
      if (prefs.getBool('setup_push_v14') == true) {
        try {
          await NotificationService.setEnabled(true);
        } catch (_) {}
      }
      await prefs.setBool('$uid:setup_bound_v14', true);
    }
  }

  Future<void> load() async {
    if (AuthService().currentUser?.isAnonymous != false) {
      if (mounted)
        Navigator.pushReplacement(
          context,
          MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
        );
      return;
    }
    try {
      final result = await api.call(
        '/access/admit',
        body: {'termsVersion': 14, 'code': code.text.trim()},
      );
      if (result['allowed'] == true) {
        await bind();
        if (mounted) setState(() => allowed = true);
      }
    } on AppApiError catch (value) {
      if (mounted) setState(() => error = value.message);
      try {
        final value = await api.call('/access/status');
        if (mounted) setState(() => state = value);
      } catch (_) {}
    } catch (_) {
      if (mounted) setState(() => error = 'تعذّر فتح الحساب. جرّب تاني.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> request() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await api.call('/access/request', body: {'message': message.text.trim()});
      state = await api.call('/access/status');
      if (mounted) setState(() => error = 'طلبك وصل. تقدر تتابع حالته من هنا.');
    } on AppApiError catch (value) {
      if (mounted) setState(() => error = value.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> logout() async {
    await NotificationService.detach();
    await AuthService().signOut();
    if (mounted)
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
        (_) => false,
      );
  }

  @override
  Widget build(BuildContext context) {
    if (allowed)
      return UsageTracker(
        key: ValueKey(api.uid),
        child: const AvatarWelcomeGate(child: HomeShell()),
      );
    if (busy && state == null && error == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final requestState = state?['request'] as Map?;
    return Directionality(
      textDirection: uiDirection(context),
      child: Scaffold(
        appBar: AppBar(
          title: const UiText('دعوتك لمعلش'),
          actions: [
            TextButton(
              onPressed: busy ? null : logout,
              child: const UiText('خروج'),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              UiText(
                'مكانك مستنيك 🤍',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 12),
              const UiText(
                'اكتب كود الدعوة لو معاك واحد، أو ابعت طلب للإدارة من نفس حساب Google وهتقدر تتابع الرد هنا.',
              ),
              const SizedBox(height: 20),
              TextField(
                controller: code,
                enabled: !busy,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: tr(context, 'كود الدعوة'),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: busy
                    ? null
                    : () {
                        setState(() => busy = true);
                        load();
                      },
                child: const UiText('دخول / مراجعة حالة الطلب'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: UiText(error!),
                ),
              if (requestState != null)
                UiText(
                  'حالة طلبك: ${{'pending': 'قيد المراجعة', 'approved': 'اتقبل، اضغط مراجعة الحالة للدخول', 'declined': 'مقدرناش نوفر دعوة دلوقتي'}[requestState['status']] ?? 'قيد المراجعة'}',
                ),
              if (requestState == null) ...[
                const Divider(height: 32),
                TextField(
                  controller: message,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: tr(context, 'رسالة للإدارة — اختياري'),
                    hintText: tr(context, 'من غير تفاصيل شخصية أو حساسة'),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: busy ? null : request,
                  icon: const Icon(Icons.mail_outline),
                  label: const UiText('ابعت طلب الحصول على دعوة'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
