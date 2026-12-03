import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../widgets/avatar_face.dart';
import '../../services/avatar_service.dart';

class AvatarScreen extends StatefulWidget {
  const AvatarScreen({super.key});
  @override
  State<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends State<AvatarScreen> {
  final service = AvatarService();
  String selected = avatarChoices.first.id;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    service.load().then((id) {
      if (mounted) setState(() => selected = id);
    });
  }

  Future<void> choose(String id) async {
    if (busy) return;
    setState(() {
      selected = id;
      busy = true;
    });
    try {
      await service.save(id);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(title: const Text('شخصيتي')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          Center(child: AvatarFace(id: selected, size: 140)),
          const SizedBox(height: 16),
          const Text(
            'اختار الشخصية اللي شبه مزاجك',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'اختيارك بيتحفظ في حسابك وتقدر تغيّره في أي وقت.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 14,
            children: avatarChoices
                .map(
                  (avatar) => Semantics(
                    selected: selected == avatar.id,
                    button: true,
                    child: InkWell(
                      key: Key('avatar-${avatar.id}'),
                      onTap: busy ? null : () => choose(avatar.id),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 94,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: selected == avatar.id
                                ? const Color(0xFF17324D)
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            AvatarFace(id: avatar.id, size: 72),
                            const SizedBox(height: 6),
                            Text(avatar.name),
                          ],
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 26),
          FilledButton.icon(
            onPressed: busy
                ? null
                : () => showDialog<void>(
                    context: context,
                    builder: (_) => _StoryDialog(id: selected),
                  ),
            icon: const Icon(Icons.share_outlined),
            label: const Text('اعملها ستوري'),
          ),
        ],
      ),
    ),
  );
}

class _StoryDialog extends StatefulWidget {
  final String id;
  const _StoryDialog({required this.id});
  @override
  State<_StoryDialog> createState() => _StoryDialogState();
}

class _StoryDialogState extends State<_StoryDialog> {
  final boundary = GlobalKey();
  bool busy = false;
  String phrase = 'الكلام اللي جواك، ليه مكان.';
  Future<void> share() async {
    setState(() => busy = true);
    final account = AvatarService().api;
    try {
      await WidgetsBinding.instance.endOfFrame;
      final box =
          boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3),
          data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (data == null || !account.current) return;
      final root = await getTemporaryDirectory(),
          folder = Directory('${root.path}/maalish_stories');
      await folder.create(recursive: true);
      for (final item in folder.listSync().whereType<File>()) {
        if (DateTime.now().difference(item.lastModifiedSync()).inHours > 24)
          await item.delete();
      }
      final file = File(
        '${folder.path}/maalish-${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(data.buffer.asUint8List());
      if (!account.current) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: 'مكانك الخاص للكلام براحتك 🤍\nhttps://maalish.pages.dev/',
        ),
      );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذّر تجهيز الستوري. جرّب تاني.')),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget story() => RepaintBoundary(
    key: boundary,
    child: ColoredBox(
      color: const Color(0xFFFFF7EA),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'معلش',
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: Color(0xFF17324D),
              ),
            ),
            const SizedBox(height: 32),
            Flexible(child: AvatarFace(id: widget.id, size: 210)),
            const SizedBox(height: 28),
            Text(
              phrase,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF17324D),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              'maalish.pages.dev',
              textDirection: TextDirection.ltr,
              style: TextStyle(color: Color(0xFF58717E)),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Dialog(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: AspectRatio(aspectRatio: 9 / 16, child: story()),
          ),
          DropdownButton<String>(
            isExpanded: true,
            value: phrase,
            items:
                (const [
                      'الكلام اللي جواك، ليه مكان.',
                      'خدت وقت صغير لنفسي.',
                      'مش لازم أرتّب كلامي.',
                    ])
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(value, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
            onChanged: busy ? null : (value) => setState(() => phrase = value!),
          ),
          const Text(
            'بنشارك الشخصية والعبارة اللي اخترتها فقط.',
            style: TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: busy ? null : share,
            icon: const Icon(Icons.share),
            label: Text(busy ? 'بنجهّز الستوري…' : 'مشاركة الستوري'),
          ),
        ],
      ),
    ),
  );
}
