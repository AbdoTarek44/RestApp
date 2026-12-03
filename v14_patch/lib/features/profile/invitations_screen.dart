import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../services/app_api.dart';
import '../../services/conversation_service.dart';

class InvitationsScreen extends StatefulWidget {
  const InvitationsScreen({super.key});
  @override
  State<InvitationsScreen> createState() => _InvitationsScreenState();
}

class _InvitationsScreenState extends State<InvitationsScreen> {
  final api = AppApi();
  Map<String, dynamic>? data;
  String? error, nonce;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final value = await api.call('/access/invitations');
      if (mounted)
        setState(() {
          data = value;
          error = null;
        });
    } on AppApiError catch (value) {
      if (mounted) setState(() => error = value.message);
    }
  }

  Future<void> create() async {
    if (busy) return;
    setState(() => busy = true);
    nonce ??= ConversationService().newId();
    try {
      await api.call('/access/invitations', body: {'requestId': nonce});
      nonce = null;
      await load();
    } on AppApiError catch (value) {
      if (mounted) setState(() => error = value.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String text(String code) =>
      'دعوة ليك لمعلش 🤍\nكودك: $code\nhttps://maalish.pages.dev/?invite=$code';
  @override
  Widget build(BuildContext context) {
    final codes = List<Map<String, dynamic>>.from(
      (data?['codes'] as List? ?? []).map(
        (item) => Map<String, dynamic>.from(item as Map),
      ),
    );
    codes.sort(
      (a, b) => (b['createdAt'] as num).compareTo(a['createdAt'] as num),
    );
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('دعواتي'),
          actions: [
            IconButton(onPressed: load, icon: const Icon(Icons.refresh)),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            Text(
              'اعزم حد ياخد راحته 🤍',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            Text('رصيد الدعوات الجديدة: ${data?['remaining'] ?? '…'}'),
            const SizedBox(height: 8),
            const Text(
              'كل دعوة شخصية لاستخدام واحد. احتفظ بالكود للشخص اللي هتعزمه. الإدارة ممكن توقف كود أو تغيّر الرصيد.',
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: busy || (data?['remaining'] as num? ?? 0) < 1
                  ? null
                  : create,
              icon: const Icon(Icons.add),
              label: Text(busy ? 'بنجهّز الدعوة…' : 'إنشاء دعوة'),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(error!),
              ),
            const SizedBox(height: 18),
            for (final code in codes)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SelectableText(
                        code['code'] as String,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                        textDirection: TextDirection.ltr,
                      ),
                      Text(
                        code['status'] == 'revoked'
                            ? 'الدعوة اتوقفت'
                            : DateTime.now().millisecondsSinceEpoch >
                                  code['expiresAt']
                            ? 'انتهت صلاحيتها'
                            : code['used'] >= code['maxUses']
                            ? 'اتستخدمت'
                            : 'متاحة',
                      ),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => Clipboard.setData(
                              ClipboardData(text: text(code['code'])),
                            ),
                            icon: const Icon(Icons.copy),
                            label: const Text('نسخ'),
                          ),
                          TextButton.icon(
                            onPressed: () => SharePlus.instance.share(
                              ShareParams(text: text(code['code'])),
                            ),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('مشاركة'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (data != null && codes.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('أول دعوة تعملها هتظهر هنا.'),
              ),
          ],
        ),
      ),
    );
  }
}
