import 'package:maalish_app/localization/app_language.dart';

import '../../services/notification_service.dart';
import '../../services/voice_service.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../services/ai_service.dart';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/theme/app_theme.dart';
import '../../services/auth_service.dart';
import '../../services/memory_service.dart';
import '../auth/auth_screen.dart';
import 'settings_screen.dart';
import 'avatar_screen.dart';
import 'invitations_screen.dart';
import '../../services/avatar_service.dart';
import '../../services/app_api.dart';
import '../../widgets/avatar_face.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final service = MemoryService();
  final auth = AuthService();
  final name = TextEditingController();
  String avatarId = 'zoombo';
  String style = 'متوازن';
  bool humor = true, memory = true, adviceOnlyWhenAsked = true, loading = true;
  List<String> memories = [];
  bool guest = false;
  bool deleting = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final avatars = AvatarService();
    avatars.load().then((id) {
      if (mounted && avatars.api.current) setState(() => avatarId = id);
    });
    final p = await service.load();
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      name.text = p.nickname;
      style = p.style;
      humor = p.humor;
      memory = p.memoryEnabled;
      adviceOnlyWhenAsked = p.adviceOnlyWhenAsked;
      memories = p.memories;
      guest = prefs.getBool('guest_mode') ?? false;
      loading = false;
    });
  }

  Future<void> _save() async {
    final latest = await service.load();
    await service.save(
      latest.copyWith(
        nickname: name.text.trim(),
        style: style,
        humor: humor,
        memoryEnabled: memory,
        adviceOnlyWhenAsked: adviceOnlyWhenAsked,
      ),
    );
    if (mounted)
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: UiText('اتحفظت إعداداتك')));
  }

  Future<void> _openLogin() async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AuthScreen(fromProfile: true)),
    );
    if (ok == true) await _load();
  }

  Future<void> _logout() async {
    await NotificationService.detach();
    await auth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('guest_mode', false);
    if (mounted)
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
        (_) => false,
      );
  }

  Future<void> _deleteAccount() async {
    final user = auth.currentUser;
    if (user == null || deleting) return;
    final uid = user.uid;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const UiText('حذف حسابك وبياناتك؟'),
        content: const UiText(
          'هتتحذف محادثاتك وذكرياتك وتفضيلاتك من الحساب. العملية نهائية. لو مسجل بجوجل هنطلب منك تأكيد الدخول بنفس الحساب.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const UiText('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const UiText('احذف الحساب'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => deleting = true);
    try {
      if (!user.isAnonymous) {
        final result = await auth.signInWithGoogle();
        if (result.user?.uid != uid)
          throw StateError('اختار نفس حساب Google لتأكيد الحذف.');
      }
      final token = await auth
          .idToken(forceRefresh: true)
          .timeout(const Duration(seconds: 8));
      final endpoint = Uri.parse(AiService.buildApiUrl)
          .replace(path: '/account');
      final response = await http
          .delete(endpoint, headers: {'Authorization': 'Bearer $token'})
          .timeout(const Duration(minutes: 2));
      if (response.statusCode != 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        throw StateError(
          (data['error'] ?? 'تعذّر إكمال الحذف. جرّب تاني.').toString(),
        );
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('purge_firestore_cache', true);
      AppApi.retire(uid);
      await VoiceService().clearLocal();
      for (final key
          in prefs.getKeys().where((k) => k.startsWith('$uid:')).toList()) {
        await prefs.remove(key);
      }
      if (prefs.getString('maalish_legacy_owner') == uid) {
        for (final key in [
          'nickname',
          'style',
          'humor',
          'memory_enabled',
          'advice_only_when_asked',
          'memories_json',
          'sessions_json',
          'backend_url',
        ]) {
          await prefs.remove(key);
          await prefs.remove('local:$key');
        }
      }
      await NotificationService.detach();
      await auth.signOut();
      await prefs.setBool('guest_mode', false);
      if (mounted)
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute<void>(builder: (_) => const AuthScreen()),
          (_) => false,
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: UiText(
              error is StateError
                  ? error.message
                  : 'الحذف ما اكتملش. راجع الاتصال وجرّب تاني.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => deleting = false);
    }
  }

  Future<void> _showMemories() async {
    final owner = auth.currentUser?.uid;
    final loaded = await service.load();
    var values = [...loaded.memories];
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, update) {
          Future<void> change(String old, String? replacement) async {
            if (auth.currentUser?.uid != owner) return;
            final latest = await service.load();
            final changed = [...latest.memories];
            final index = changed.indexOf(old);
            if (index < 0) return;
            if (replacement == null) {
              changed.removeAt(index);
            } else {
              changed[index] = replacement;
            }
            await service.save(latest.copyWith(memories: changed));
            if (sheet.mounted) update(() => values = changed);
            if (mounted) setState(() => memories = changed);
          }

          return Directionality(
            textDirection: uiDirection(context),
            child: SafeArea(
              child: SizedBox(
                height: MediaQuery.of(sheet).size.height * .75,
                child: Column(
                  children: [
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: UiText(
                        'معلش فاكر عني إيه؟',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 20),
                      child: UiText(
                        'المعلومات دي بتساعد الشات الجديد يفهمك. تقدر تعدّلها أو تمسحها، وتقفل الذاكرة من الإعدادات.',
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        children: [
                          if (values.isEmpty)
                            const ListTile(
                              title: UiText('لسه مفيش معلومات محفوظة.'),
                            ),
                          ...values.map(
                            (value) => ListTile(
                              title: Text(value),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    tooltip: tr(context, 'تعديل'),
                                    icon: const Icon(Icons.edit_outlined),
                                    onPressed: () async {
                                      final controller = TextEditingController(
                                        text: value,
                                      );
                                      final replacement =
                                          await showDialog<String>(
                                            context: sheet,
                                            builder: (ctx) => AlertDialog(
                                              title: const UiText(
                                                'تعديل المعلومة',
                                              ),
                                              content: TextField(
                                                controller: controller,
                                                maxLength: 250,
                                                maxLines: 3,
                                              ),
                                              actions: [
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(ctx),
                                                  child: const UiText('رجوع'),
                                                ),
                                                TextButton(
                                                  onPressed: () =>
                                                      Navigator.pop(
                                                        ctx,
                                                        controller.text.trim(),
                                                      ),
                                                  child: const UiText('حفظ'),
                                                ),
                                              ],
                                            ),
                                          );
                                      // Controller lives until the dialog route has finished its transition.
                                      if (replacement != null &&
                                          replacement.isNotEmpty)
                                        await change(value, replacement);
                                    },
                                  ),
                                  IconButton(
                                    tooltip: tr(context, 'حذف'),
                                    icon: const Icon(Icons.delete_outline),
                                    onPressed: () => change(value, null),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    final user = AuthService.ready ? auth.currentUser : null;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          UiText('أنا ومعلش', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: user != null && !user.isAnonymous
                ? Row(
                    children: [
                      AvatarFace(id: avatarId, size: 48),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName ?? tr(context, 'حساب معلش'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              user.email ??
                                  user.phoneNumber ??
                                  tr(context, 'مسجل الدخول'),
                              style: const TextStyle(
                                color: AppColors.text2,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _logout,
                        child: const UiText('خروج'),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const UiText(
                        'أنت داخل كضيف',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 6),
                      const UiText(
                        'اربط حساب Google عشان تقدر ترجع لذاكرتك وسجل جلساتك من أجهزة تانية.',
                        style: TextStyle(color: AppColors.text2),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton(
                        onPressed: _openLogin,
                        child: const UiText('سجل بحساب Google'),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 22),
          const UiText('معلش يناديني'),
          const SizedBox(height: 8),
          TextField(
            controller: name,
            decoration: InputDecoration(
              hintText: tr(context, 'اسمك أو اللقب اللي تحبه'),
            ),
          ),
          const SizedBox(height: 20),
          const UiText('طريقة كلام معلش'),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'متوازن', label: UiText('متوازن')),
              ButtonSegment(value: 'هادي', label: UiText('هادي')),
              ButtonSegment(value: 'صاحبي', label: UiText('صاحبي')),
              ButtonSegment(value: 'ساخر', label: UiText('ساخر')),
            ],
            selected: {style},
            onSelectionChanged: (v) => setState(() => style = v.first),
          ),
          const SizedBox(height: 22),
          SwitchListTile(
            value: humor,
            onChanged: (v) => setState(() => humor = v),
            title: const UiText('عادي تهزر معايا'),
          ),
          SwitchListTile(
            value: memory,
            onChanged: (v) => setState(() => memory = v),
            title: const UiText('افتكر المواضيع المهمة'),
          ),
          SwitchListTile(
            value: adviceOnlyWhenAsked,
            onChanged: (v) => setState(() => adviceOnlyWhenAsked = v),
            title: const UiText('متدينيش نصايح إلا لما أطلب'),
          ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: _save,
            child: const UiText('احفظ الإعدادات'),
          ),
          const Divider(height: 30),
          ListTile(
            leading: const Icon(Icons.face_rounded),
            title: const UiText('شخصيتي'),
            subtitle: const UiText('مجموعتك والمكافآت اللي فتحتها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const AvatarScreen()),
              );
              if (mounted) await _load();
            },
          ),
          ListTile(
            leading: const Icon(Icons.emoji_emotions_outlined),
            title: const UiText('شارك معلش'),
            subtitle: const UiText('كارت الشخصية باسم معلش ورابط التطبيق'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => showMaalishStory(context),
          ),
          ListTile(
            leading: const Icon(Icons.confirmation_number_outlined),
            title: const UiText('دعواتي'),
            subtitle: const UiText('رصيد الدعوات والأكواد اللي شاركتها'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const InvitationsScreen(),
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.settings_outlined),
            title: const UiText('إعدادات التطبيق'),
            subtitle: const UiText('الإشعارات، الميكروفون والخصوصية'),
            trailing: const Icon(Icons.chevron_left),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
          const Divider(height: 34),
          ListTile(
            onTap: _showMemories,
            title: const UiText('معلش فاكر عني إيه؟'),
            trailing: const Icon(Icons.chevron_left_rounded),
          ),
          ListTile(
            enabled: !deleting,
            onTap: _deleteAccount,
            leading: const Icon(Icons.person_remove_outlined),
            title: UiText(
              deleting ? 'جاري حذف الحساب…' : 'حذف الحساب وبياناته',
            ),
          ),
          ListTile(
            onTap: NotificationService.openPrivacy,
            title: const UiText('الخصوصية'),
            subtitle: const UiText(
              'محادثاتك وذاكرتك محفوظين في حسابك مع نسخة على جهازك، وبيتعالجوا عبر خدمات ذكاء اصطناعي خارجية لتوليد الرد. تقدر تحذف المحادثات أو الذكريات، وتشوف تفاصيل معالجة البيانات في السياسة الكاملة.',
            ),
            trailing: const Icon(Icons.lock_outline_rounded),
          ),
          const SizedBox(height: 24),
          Center(
            child: Image.asset(
              'assets/branding/maalish-icon.png',
              width: 64,
              height: 64,
            ),
          ),
          const SizedBox(height: 12),
          const Center(
            child: UiText(
              'معلش — مساحة للكلام براحتك',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                Image.asset(
                  'assets/branding/increase-logo.png',
                  height: 40,
                  fit: BoxFit.contain,
                  semanticLabel: 'Increase',
                ),
                const SizedBox(height: 12),
                const UiText(
                  'تطبيق معلش تابع لشركة Increase',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const UiText(
                  '© 2026 Increase. جميع الحقوق محفوظة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.text2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
