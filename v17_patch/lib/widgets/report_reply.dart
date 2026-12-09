import 'package:flutter/material.dart';

import '../localization/app_language.dart';
import '../services/app_api.dart';

const reportReasons = <String, String>{
  'unsafe': 'نصيحة خطرة أو إيذاء',
  'abuse': 'إساءة أو كراهية',
  'sexual': 'محتوى جنسي غير مناسب',
  'privacy': 'مشكلة خصوصية',
  'incorrect': 'معلومة مضللة',
  'other': 'سبب آخر',
};

class ReportReplyButton extends StatelessWidget {
  final String conversationId, messageId;
  final Future<void> Function(Map<String, dynamic>)? send;
  const ReportReplyButton({
    super.key,
    required this.conversationId,
    required this.messageId,
    this.send,
  });
  @override
  Widget build(BuildContext context) => TextButton.icon(
    key: ValueKey('report-' + messageId),
    icon: const Icon(Icons.flag_outlined, size: 16),
    label: const UiText('إبلاغ عن الرد', style: TextStyle(fontSize: 12)),
    onPressed: () => showDialog<void>(
      context: context,
      builder: (_) => _ReportForm(
        send:
            send ??
            (body) async {
              await AppApi().call(
                '/content-reports',
                body: {
                  ...body,
                  'conversationId': conversationId,
                  'messageId': messageId,
                },
              );
            },
      ),
    ),
  );
}

class _ReportForm extends StatefulWidget {
  final Future<void> Function(Map<String, dynamic>) send;
  const _ReportForm({required this.send});
  @override
  State<_ReportForm> createState() => _ReportFormState();
}

class _ReportFormState extends State<_ReportForm> {
  String reason = 'other';
  bool consent = false, busy = false, sent = false;
  String? error;
  final note = TextEditingController();
  @override
  void dispose() {
    note.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!consent || busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.send({
        'reason': reason,
        'note': note.text.trim(),
        'consent': true,
      });
      if (mounted) setState(() => sent = true);
    } catch (_) {
      if (mounted)
        setState(
          () => error =
              'تعذّر إرسال البلاغ. الرد لازم يكون محفوظ ومتزامن؛ جرّب تاني.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: uiDirection(context),
    child: AlertDialog(
      title: UiText(sent ? 'البلاغ وصل' : 'إبلاغ عن الرد'),
      scrollable: true,
      content: sent
          ? const UiText(
              'شكرًا لتنبيهنا. هنراجع الرد لتحسين أمان معلش. البلاغ مش خدمة طوارئ.',
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const UiText(
                  'هنبعت الرد اللي اخترته وملاحظتك فقط للإدارة مع معرّف حسابك لمراجعة البلاغ. باقي المحادثة مش هيتبعت. عند إغلاق البلاغ بنحذف نصه وملاحظتك، وحذف حسابك يحذف البلاغات المرتبطة بيه.',
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: reason,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: tr(context, 'سبب البلاغ'),
                  ),
                  items: reportReasons.entries
                      .map(
                        (e) => DropdownMenuItem(
                          value: e.key,
                          child: UiText(e.value),
                        ),
                      )
                      .toList(),
                  onChanged: busy ? null : (v) => setState(() => reason = v!),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const Key('report-note'),
                  controller: note,
                  maxLength: 500,
                  maxLines: 3,
                  enabled: !busy,
                  decoration: InputDecoration(
                    labelText: tr(context, 'ملاحظة — اختياري'),
                    hintText: tr(context, 'من غير بيانات شخصية إضافية'),
                  ),
                ),
                CheckboxListTile(
                  key: const Key('report-consent'),
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  onChanged: busy
                      ? null
                      : (v) => setState(() => consent = v ?? false),
                  title: const UiText('موافق أشارك الرد وملاحظتي للمراجعة'),
                ),
                if (error != null)
                  UiText(error!, style: const TextStyle(color: Colors.red)),
              ],
            ),
      actions: sent
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const UiText('تمام'),
              ),
            ]
          : [
              TextButton(
                onPressed: busy ? null : () => Navigator.pop(context),
                child: const UiText('إلغاء'),
              ),
              FilledButton(
                key: const Key('report-submit'),
                onPressed: consent && !busy ? submit : null,
                child: UiText(busy ? 'جاري الإرسال…' : 'إرسال البلاغ'),
              ),
            ],
    ),
  );
}
