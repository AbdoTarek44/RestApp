import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/maalish_face.dart';
import '../chat/chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final input = TextEditingController();
  String? selected;
  static const moods = [
    ('angry', 'angry', '😡', 'متنرفز'),
    ('sad', 'sad', '😞', 'زعلان'),
    ('anxious', 'anxious', '😰', 'قلقان'),
    ('betrayed', 'sad', '💔', 'مخذول'),
    ('confused', 'other', '😵‍💫', 'تايه'),
    ('amused', 'neutral', '😂', 'موقف عبثي'),
  ];
  void start({bool voice = false}) {
    final text = input.text.trim();
    final options = moods.where((m) => m.$1 == selected).toList();
    final mood = options.isEmpty ? null : options.single;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          initialText: text,
          initialMood: mood?.$2,
          initialMoodLabel: mood?.$4,
          startInVoiceMode: voice,
          onInitialCommitted: () {
            if (mounted && input.text.trim() == text) input.clear();
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: ListView(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 28),
      children: [
        const Text(
          'أهلًا بيك 👋',
          style: TextStyle(color: AppColors.text2, fontSize: 15),
        ),
        const SizedBox(height: 8),
        Text('مالك؟', style: Theme.of(context).textTheme.displayLarge),
        const SizedBox(height: 20),
        const Center(child: MaalishFace(expression: 'neutral', size: 142)),
        const SizedBox(height: 22),
        TextField(
          key: const Key('home-draft'),
          controller: input,
          minLines: 3,
          maxLines: 6,
          textInputAction: TextInputAction.newline,
          decoration: const InputDecoration(
            hintText: 'احكي اللي مضايقك براحتك…',
          ),
        ),
        const SizedBox(height: 24),
        Text('حاسس بإيه؟', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: moods
              .map(
                (m) => ChoiceChip(
                  key: Key('home-mood-${m.$1}'),
                  selected: selected == m.$1,
                  onSelected: (value) =>
                      setState(() => selected = value ? m.$1 : null),
                  label: Text('${m.$3}  ${m.$4}'),
                  selectedColor: AppColors.softBlue,
                  backgroundColor: Colors.white,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 28),
        ElevatedButton(
          key: const Key('home-start'),
          onPressed: () => start(),
          child: const Text('ابدأ فضفضة'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => start(voice: true),
          icon: const Icon(Icons.mic_rounded),
          label: const Text('فضفض برسالة صوتية'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
        ),
      ],
    ),
  );
}
