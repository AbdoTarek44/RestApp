import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../widgets/avatar_face.dart';
import '../../widgets/maalish_face.dart';
import '../../services/avatar_service.dart';

Future<void> showMaalishStory(BuildContext context) => showDialog<void>(
  context: context,
  builder: (_) => const _StoryDialog(id: 'maalish'),
);

String rewardCondition(Map<String, dynamic> rule) {
  final n = rule['threshold'] ?? 0;
  return switch (rule['metric']) {
    'completed' => 'إنهاء $n فضفضة',
    'resumedDays' => 'تكملة فضفضات قديمة في $n يوم مختلف',
    _ => 'استخدام معلش في $n يوم مختلف',
  };
}

class AvatarWelcomeGate extends StatefulWidget {
  final Widget child;
  const AvatarWelcomeGate({super.key, required this.child});
  @override
  State<AvatarWelcomeGate> createState() => _AvatarWelcomeGateState();
}

class _AvatarWelcomeGateState extends State<AvatarWelcomeGate> {
  late final Future<AvatarCollection> loaded = AvatarService().loadCollection();
  bool done = false;
  @override
  Widget build(BuildContext context) => FutureBuilder<AvatarCollection>(
    future: loaded,
    builder: (context, snapshot) {
      if (done || snapshot.data?.selectedOnce == true) return widget.child;
      if (snapshot.connectionState != ConnectionState.done)
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      return AvatarScreen(
        firstRun: true,
        onDone: () => setState(() => done = true),
      );
    },
  );
}

class AvatarScreen extends StatefulWidget {
  final bool firstRun;
  final VoidCallback? onDone;
  const AvatarScreen({super.key, this.firstRun = false, this.onDone});
  @override
  State<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends State<AvatarScreen> {
  final service = AvatarService();
  AvatarCollection collection = AvatarCollection.empty();
  String selected = 'zoombo';
  bool busy = false, loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final value = await service.loadCollection();
    if (!mounted || !service.api.current) return;
    setState(() {
      collection = value;
      selected = value.selected;
      loading = false;
    });
    final prefs = await SharedPreferences.getInstance(),
        key = '${service.api.uid}:rewards_seen_v15';
    final seen = prefs.getStringList(key) ?? [],
        fresh = value.earned.where((id) => !seen.contains(id)).toList();
    if (fresh.isEmpty || !mounted) return;
    await prefs.setStringList(key, value.earned.toList());
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.auto_awesome,
                color: Color(0xFFE6AC38),
                size: 42,
              ),
              const SizedBox(height: 10),
              const Text(
                'مجموعتك كبرت! 🎉',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.center,
                children: fresh
                    .map(
                      (id) => Padding(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          children: [
                            AvatarFace(id: id, size: 84),
                            Text(avatarById(id).name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
              const Text(
                'الشخصيات دي بقت عندك. اختار اللي يعجبك أو خليك بشخصيتك.',
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('أشوف مجموعتي'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> choose(String id) async {
    if (busy || loading) return;
    setState(() => busy = true);
    try {
      await service.save(id);
      if (mounted)
        setState(() {
          selected = id;
          error = null;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'تعذّر حفظ الاختيار. اتأكد من الاتصال وجرّب تاني.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Map<String, dynamic> ruleFor(AvatarChoice avatar) =>
      collection.rules.firstWhere(
        (r) => r['id'] == avatar.id,
        orElse: () => {
          'id': avatar.id,
          'metric': avatar.metric,
          'threshold': avatar.threshold,
          'enabled': true,
        },
      );
  Widget tile(AvatarChoice avatar) {
    final owns = collection.owns(avatar.id),
        rule = ruleFor(avatar),
        current = (collection.progress[rule['metric']] as num?)?.toInt() ?? 0,
        goal = (rule['threshold'] as num?)?.toInt() ?? 1;
    final label = owns
        ? avatar.name
        : '${avatar.name}، مقفولة، ${rewardCondition(rule)}';
    return Semantics(
      label: label,
      button: true,
      selected: selected == avatar.id,
      child: InkWell(
        key: Key('avatar-${avatar.id}'),
        borderRadius: BorderRadius.circular(22),
        onTap: busy || loading
            ? null
            : owns
            ? () => choose(avatar.id)
            : () => showModalBottomSheet<void>(
                context: context,
                builder: (ctx) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AvatarFace(id: avatar.id, size: 120),
                        Text(
                          avatar.name,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          rule['enabled'] == false
                              ? 'فتح الشخصية متوقف مؤقتًا'
                              : rewardCondition(rule),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 8),
                        Text('$current / $goal'),
                        const Text(
                          'الأيام مش لازم تكون متتالية، ومفيش شخصية بتضيع منك.',
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('تمام'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
        child: Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: owns ? Colors.white : const Color(0xFFEEF0F0),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              width: 2,
              color: selected == avatar.id
                  ? const Color(0xFF389B85)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                alignment: Alignment.bottomRight,
                children: [
                  Opacity(
                    opacity: owns ? 1 : .42,
                    child: AvatarFace(id: avatar.id, size: 76),
                  ),
                  if (!owns)
                    const Icon(
                      Icons.lock_rounded,
                      size: 22,
                      color: Color(0xFF17324D),
                    ),
                  if (selected == avatar.id)
                    const Icon(Icons.check_circle, color: Color(0xFF389B85)),
                ],
              ),
              const SizedBox(height: 7),
              Text(
                avatar.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              if (!owns)
                Text(
                  rule['enabled'] == false
                      ? 'متوقفة مؤقتًا'
                      : '$current / $goal',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF58717E),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget group(String title, String tier) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 14),
      LayoutBuilder(
        builder: (ctx, constraints) {
          final count = constraints.maxWidth >= 620
              ? 4
              : constraints.maxWidth < 315
              ? 2
              : 3;
          return GridView.count(
            crossAxisCount: count,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 10,
            childAspectRatio: .72,
            children: avatarChoices
                .where((a) => a.tier == tier)
                .map(tile)
                .toList(),
          );
        },
      ),
    ],
  );
  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.firstRun,
        title: Text(widget.firstRun ? 'اختار كائنك' : 'شخصيتي ومجموعتي'),
        actions: [
          IconButton(
            onPressed: loading || busy
                ? null
                : () {
                    setState(() => loading = true);
                    load();
                  },
            icon: const Icon(Icons.refresh),
            tooltip: 'تحديث التقدم',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(child: AvatarFace(id: selected, size: 138)),
          const SizedBox(height: 10),
          Text(
            avatarById(selected).name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'شخصيتك باختيارك. وكل كائن تفتحه بيفضل عندك.',
            textAlign: TextAlign.center,
          ),
          if (loading) const LinearProgressIndicator(),
          if (error != null)
            Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 20),
          if (widget.firstRun)
            FilledButton(
              onPressed: busy || loading
                  ? null
                  : () async {
                      await choose(selected);
                      if (error == null) widget.onDone?.call();
                    },
              child: Text(busy ? 'بنحفظ…' : 'دي شخصيتي، يلا نبدأ'),
            ),
          if (!widget.firstRun)
            FilledButton.icon(
              onPressed: busy || loading
                  ? null
                  : () => showDialog<void>(
                      context: context,
                      builder: (_) => _StoryDialog(id: selected),
                    ),
              icon: const Icon(Icons.share_outlined),
              label: const Text('شارك شخصيتك من معلش'),
            ),
          const SizedBox(height: 26),
          group('كائنات البداية', 'starter'),
          const SizedBox(height: 28),
          group('تتفتح معاك واحدة واحدة', 'reward'),
          const SizedBox(height: 20),
          const Text(
            'الفضفضة للمكافآت: رسالتين منك وردّين من معلش، وبعدها إنهاء الفضفضة. بحد أقصى فضفضتين في اليوم. الكتابة والفويس زي بعض. التقدم يبدأ مع النسخة دي، ومش محتاج تطوّل كلامك أو تدخل كل يوم.',
            style: TextStyle(color: Color(0xFF58717E), height: 1.6),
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
          text:
              'معلش — مكانك الخاص للكلام براحتك 🤍\nhttps://maalish.pages.dev/',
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
            Flexible(
              child: widget.id == 'maalish'
                  ? const MaalishFace(expression: 'neutral', size: 210)
                  : AvatarFace(id: widget.id, size: 210),
            ),
            const SizedBox(height: 12),
            Text(
              widget.id == 'maalish'
                  ? 'لمض وقلبه طيب'
                  : avatarById(widget.id).name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF17324D),
              ),
            ),
            const SizedBox(height: 20),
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
