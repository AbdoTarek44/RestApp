import 'package:maalish_app/localization/app_language.dart';
import 'package:flutter/material.dart';

import '../../services/auth_service.dart';
import '../../widgets/maalish_face.dart';
import 'access_gate.dart';

class AuthScreen extends StatefulWidget {
  final bool fromProfile;
  const AuthScreen({super.key, this.fromProfile = false});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool busy = false;
  String? error;
  Future<void> login({bool request = false}) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await AuthService().signInWithGoogle();
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(
          builder: (_) => AccessGate(requestOnOpen: request),
        ),
        (_) => false,
      );
    } catch (_) {
      if (mounted)
        setState(() => error = 'مقدرناش نكمل الدخول بحساب Google. جرّب تاني.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: uiDirection(context),
    child: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const MaalishFace(expression: 'neutral', size: 120),
                const SizedBox(height: 24),
                const UiText(
                  'معلش',
                  style: TextStyle(fontSize: 42, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                const UiText('مكانك الخاص للكلام براحتك.'),
                const SizedBox(height: 28),
                FilledButton.icon(
                  onPressed: busy ? null : () => login(),
                  icon: const Icon(Icons.g_mobiledata, size: 28),
                  label: UiText(busy ? 'بنفتح حسابك…' : 'الدخول بحساب Google'),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: busy ? null : () => login(request: true),
                  child: const UiText('محتاج دعوة؟ ابعتلنا طلب'),
                ),
                const SizedBox(height: 16),
                const UiText(
                  'لو التسجيل بالدعوات، هتقدر تدخل الكود بعد تسجيل حسابك أو تتابع طلبك. حسابك الحالي يفضل متاح لو التسجيل الجديد اتقفل.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: UiText(
                      error!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
