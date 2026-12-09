import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../localization/app_language.dart';
import '../../widgets/maalish_face.dart';

class PlayNoticeScreen extends StatefulWidget {
  final Future<void> Function() onDone;
  const PlayNoticeScreen({super.key, required this.onDone});
  @override
  State<PlayNoticeScreen> createState() => _PlayNoticeScreenState();
}

class _PlayNoticeScreenState extends State<PlayNoticeScreen> {
  bool accepted = false, busy = false;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: MaalishFace(expression: 'comforting', size: 130),
            ),
            const SizedBox(height: 20),
            const UiText(
              'مساحة للكلام، بحدود واضحة',
              style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const UiText(
              'معلش رفيق فضفضة بالذكاء الاصطناعي للبالغين من ١٨ سنة. مش طبيب أو معالج، ومش جهاز طبي، ومش بيقدّم تشخيص أو علاج أو بديل للرعاية المتخصصة. الردود ممكن تخطئ؛ ارجع لمختص مؤهل لأي نصيحة أو قرار طبي.',
            ),
            const SizedBox(height: 16),
            const UiText(
              'لو في خطر مباشر عليك أو على شخص تاني، تواصل فورًا مع شخص موثوق أو خدمات الطوارئ المحلية. معلش والبلاغات مش خدمات طوارئ ولا متابعة بشرية فورية.',
            ),
            const SizedBox(height: 16),
            const UiText(
              'تقدر تبلغ عن أي رد من داخل الشات. الرد المُبلّغ عنه وملاحظتك فقط بيتشاركوا مع الإدارة بعد موافقتك، وباقي كلامك يفضل خاص.',
            ),
            CheckboxListTile(
              key: const Key('play-notice-consent'),
              contentPadding: EdgeInsets.zero,
              value: accepted,
              onChanged: busy
                  ? null
                  : (v) => setState(() => accepted = v ?? false),
              title: const UiText('عمري ١٨ سنة أو أكتر وفهمت حدود الخدمة'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('play-notice-continue'),
              onPressed: accepted && !busy
                  ? () async {
                      setState(() => busy = true);
                      final p = await SharedPreferences.getInstance();
                      await p.setBool('play_notice_v17', true);
                      if (mounted) await widget.onDone();
                    }
                  : null,
              child: const UiText('فهمت، نكمل'),
            ),
          ],
        ),
      ),
    ),
  );
}
