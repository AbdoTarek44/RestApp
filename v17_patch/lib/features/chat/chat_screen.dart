import '../../widgets/report_reply.dart';

import 'package:maalish_app/localization/app_language.dart';

import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/chat_message.dart';
import '../../models/conversation.dart';
import '../../services/conversation_service.dart';
import '../../services/ai_service.dart';
import '../../services/insights_service.dart';
import '../../services/notification_service.dart';
import '../../services/memory_service.dart';
import '../../services/voice_service.dart';
import '../../services/rewards_service.dart';
import '../../widgets/voice_composer.dart';
import '../../widgets/voice_bubble.dart';
import '../../widgets/maalish_face.dart';

class ChatScreen extends StatefulWidget {
  final String initialText;
  final String? conversationId;
  final String? initialMood, initialMoodLabel;
  final bool startInVoiceMode;
  final VoidCallback? onInitialCommitted;
  const ChatScreen({
    super.key,
    this.initialText = '',
    this.conversationId,
    this.initialMood,
    this.initialMoodLabel,
    this.startInVoiceMode = false,
    this.onInitialCommitted,
  });
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final ai = AiService();
  final insights = InsightsService();
  late final String insightRunId;
  String beforeMood = 'skip';
  bool moodAsked = false, moodPrompting = false, shareThisRun = false;
  final voice = VoiceService();
  final rewards = RewardsService();
  Future<void>? rewardOpen;
  bool insightStarted = false;
  String streamText = '';
  bool processingVoice = false;
  final memory = MemoryService();
  final messages = <ChatMessage>[];

  String expression = 'listening';
  bool showIntent = false,
      safetyMode = false,
      ended = false,
      typing = false,
      listening = false;
  String latestTitle = '';
  String latestEmotion = '';
  List<String> latestCategories = const [];
  final conversations = ConversationService();
  Conversation? conversation;
  bool opening = true;
  String? saveError;
  final scroll = ScrollController();
  StreamSubscription<void>? _syncSubscription;
  bool syncPending = false;
  String? requestError;

  @override
  void initState() {
    super.initState();
    insightRunId = conversations.newId();
    if (widget.conversationId == null && widget.initialMood != null) {
      beforeMood = widget.initialMood!;
      moodAsked = true;
    }
    _syncSubscription = conversations.changes.listen((_) => _syncStatus());
    WidgetsBinding.instance.addPostFrameCallback((_) => _open());
  }

  Future<void> _syncStatus() async {
    final value = conversation;
    if (value == null) return;
    final waiting = await conversations.pending(value.id);
    if (mounted && conversations.current) setState(() => syncPending = waiting);
  }

  Future<void> _open() async {
    unawaited(conversations.retryPending());
    try {
      if (widget.conversationId != null) {
        conversation = await conversations.open(widget.conversationId!);
        if (!mounted) return;
        messages.addAll(conversation!.messages.map((m) => m.message));
        rewardOpen = rewards.opened(conversation!.id);
        if (messages.isNotEmpty && messages.last.fromUser) requestError = 'في رسالة محفوظة لسه ما جالهاش رد. اضغط إعادة المحاولة لما تكون جاهز.';
      }
      if (!mounted) return;
      setState(() => opening = false);
      _scrollToEnd();
      if (widget.conversationId == null &&
          widget.initialText.trim().isNotEmpty) {
        await send(widget.initialText);
        if (mounted && messages.isEmpty) input.text = widget.initialText;
      }
    } catch (_) {
      if (mounted)
        setState(() {
          opening = false;
          saveError = 'مقدرناش نفتح الفضفضة. ارجع وجرّب تاني.';
        });
    }
  }

  void _scrollToEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients)
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
  });

  Future<void> _persist({String? mood, bool closed = false}) async {
    if (messages.isEmpty) return;
    final first = messages.first;
    final old =
        conversation ??
        Conversation(
          id: conversations.newId(),
          title: first.isVoice
              ? 'رسالة صوتية'
              : first.text.length > 45
              ? first.text.substring(0, 45)
              : first.text,
          preview: '',
          createdAt: first.createdAt,
          lastMessageAt: first.createdAt,
        );
    final saved = <SavedMessage>[], added = <SavedMessage>[];
    for (var i = 0; i < messages.length; i++) {
      final previous = i < old.messages.length ? old.messages[i] : null;
      final item = SavedMessage(
        previous?.id ?? messages[i].voiceId ?? conversations.newId(),
        messages[i],
      );
      saved.add(item);
      if (previous == null ||
          previous.message.voiceTranscript != messages[i].voiceTranscript)
        added.add(item);
    }
    final preview = messages.last.text;
    conversation = old.copyWith(
      messages: saved,
      closed: closed,
      title: latestTitle.isEmpty
          ? old.title
          : latestTitle.substring(0, latestTitle.length.clamp(0, 120)),
      preview: preview.length > 160 ? preview.substring(0, 160) : preview,
      lastMessageAt: messages.last.createdAt,
      mood: mood,
      beforeMood: beforeMood,
    );
    // Commit all new IDs to the local outbox before any network request.
    await conversations.store(conversation!, added);
    if (mounted) setState(() => saveError = null);
  }

  Future<void> _askMood() async {
    if (moodAsked) {
      _startInsights();
      return;
    }
    moodAsked = true;
    var selected = 'skip';
    if (!mounted) return;
    final result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheet, update) => Directionality(
          textDirection: uiDirection(context),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const UiText(
                    'حاسس بإيه دلوقتي؟',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const UiText('اختياري، ومفيش إجابة صح أو غلط.'),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final choice in const {
                        'angry': '😤 متنرفز',
                        'stressed': '😣 مضغوط',
                        'sad': '😔 زعلان',
                        'anxious': '😟 قلقان',
                        'lonely': '🫂 حاسس بوحدة',
                        'neutral': '🙂 عادي',
                        'other': 'حاجة تانية',
                      }.entries)
                        ChoiceChip(
                          label: UiText(choice.value),
                          selected: selected == choice.key,
                          onSelected: (_) =>
                              update(() => selected = choice.key),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => Navigator.pop(sheet, selected),
                    child: const UiText('يلا نحكي'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(sheet, 'skip'),
                    child: const UiText('أتخطى اختيار الشعور'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    beforeMood = result ?? 'skip';
    _startInsights();
  }

  void _startInsights() {
    shareThisRun = true;
    if (insightStarted) return;
    insightStarted = true;
    unawaited(
      insights.report(
        runId: insightRunId,
        phase: 'start',
        beforeMood: beforeMood,
      ),
    );
  }

  Future<bool> _authorizeVoice() async {
    if (typing || opening || moodPrompting || !conversations.current)
      return false;
    return insights.requireDisclosure(context);
  }

  Future<void> _sendVoice(String id, String path, int duration) async {
    if (typing || !conversations.current) throw StateError('Unavailable');
    final message = ChatMessage(
      text: 'رسالة صوتية',
      fromUser: true,
      voiceId: id,
      localAudioPath: path,
      durationMs: duration,
    );
    setState(() {
      messages.add(message);
      typing = true;
      requestError = null;
    });
    try {
      await _persist();
    } catch (_) {
      if (mounted)
        setState(() {
          messages.remove(message);
          typing = false;
        });
      rethrow;
    }
    unawaited(NotificationService.recordActivity());
    _scrollToEnd();
    if (!mounted) return;
    moodPrompting = true;
    try {
      await _askMood();
    } finally {
      moodPrompting = false;
    }
    await _requestReply();
  }

  Future<void> send(String value) async {
    final text = value.trim();
    if (text.isEmpty ||
        typing ||
        listening ||
        opening ||
        moodPrompting ||
        !conversations.current)
      return;
    if (text.length > 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: UiText(
            'خلّي الرسالة أقل من ٥٠٠٠ حرف وقسّم الكلام على رسايل.',
          ),
        ),
      );
      return;
    }
    moodPrompting = true;
    bool accepted;
    try {
      accepted = await insights.requireDisclosure(context);
    } finally {
      moodPrompting = false;
    }
    if (!accepted || !mounted || !conversations.current) return;
    setState(() {
      messages.add(ChatMessage(text: text, fromUser: true));
      input.clear();
      typing = true;
    });

    unawaited(NotificationService.recordActivity());
    _scrollToEnd();
    try {
      await _persist();
    } catch (_) {
      if (mounted)
        setState(() {
          typing = false;
          saveError = 'تعذّر حفظ الرسالة على الجهاز؛ جرّب الحفظ تاني.';
        });
      return;
    }
    if (!mounted || !conversations.current) return;
    if (widget.conversationId == null && widget.initialText.trim() == text)
      widget.onInitialCommitted?.call();
    if (!insightStarted) {
      moodPrompting = true;
      try {
        await _askMood();
      } finally {
        moodPrompting = false;
      }
      if (!mounted || !conversations.current) return;
    }
    await _requestReply();
  }

  Future<void> _requestReply() async {
    if (messages.isEmpty || !mounted) return;
    setState(() {
      typing = true;
      requestError = null;
      streamText = '';
    });
    try {
      if (!conversations.current) throw StateError('Account changed');
      for (var i = 0; i < messages.length; i++) {
        final message = messages[i];
        if (!message.isVoice || message.voiceReady) continue;
        if (mounted)
          setState(() {
            streamText = '';
            processingVoice = true;
          });
        // Parent metadata must reach Firestore before the authenticated upload.
        if (!await conversations.flush(conversation!.id))
          throw AiRequestException(
            'الفضفضة محفوظة على الجهاز. اتصل بالإنترنت واضغط إعادة المحاولة لإرسال الفويس.',
          );
        final transcript = await voice.upload(
          conversation!.id,
          message.voiceId!,
          message.localAudioPath!,
          message.durationMs,
        );
        if (!conversations.current) return;
        messages[i] = message.transcribed(transcript);
        await _persist();
      }
      if (mounted) setState(() => processingVoice = false);
      final r = await ai.reply(
        messages,
        conversationSummary: conversation?.summary ?? '',
        onSafety: (value) {
          if (mounted && conversations.current)
            setState(() {
              safetyMode = value;
              if (value) showIntent = false;
            });
        },
        onText: (value) {
          if (mounted && conversations.current) {
            setState(() => streamText = value);
            _scrollToEnd();
          }
        },
      );
      if (!conversations.current) return;
      final displayClock = Stopwatch()..start();
      void applyReply() {
        streamText = '';
        expression = r.expression;
        showIntent = r.showIntentChoices;
        safetyMode = r.safetyMode;
        if (r.conversationSummary.isNotEmpty && conversation != null)
          conversation = conversation!.copyWith(summary: r.conversationSummary);
        if (r.sessionTitle.trim().isNotEmpty)
          latestTitle = r.sessionTitle.trim();
        if (r.emotion.trim().isNotEmpty) latestEmotion = r.emotion.trim();
        if (r.categories.isNotEmpty) latestCategories = r.categories;
        messages.add(ChatMessage(text: r.text, fromUser: false));
      }

      if (mounted) {
        setState(applyReply);
      } else {
        applyReply();
      }
      final trace = ai.lastTrace;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        displayClock.stop();
        trace?.timings['display'] = displayClock.elapsedMilliseconds;
      });
      _scrollToEnd();
      try {
        await _persist();
      } catch (_) {
        if (mounted)
          setState(
            () => saveError = 'الرد ظاهر، لكن حفظه تعذّر. اضغط إعادة الحفظ.',
          );
      }
      if (mounted) setState(() => typing = false);
      if (shareThisRun)
        unawaited(
          insights.report(
            runId: insightRunId,
            phase: 'progress',
            beforeMood: beforeMood,
            categories: latestCategories
                .where((v) => _topicCodes.contains(v))
                .toList(),
          ),
        );
      unawaited(_remember(r.memoryCandidates));
      unawaited(_rewardEvent('activity'));
    } on AiRequestException catch (error) {
      if (mounted)
        setState(() {
          typing = false;
          streamText = '';
          requestError = error.message;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          typing = false;
          streamText = '';
          requestError = 'تعذّر استلام الرد. جرّب تاني.';
        });
    } finally {
      if (mounted) setState(() => processingVoice = false);
    }
  }

  @override
  void dispose() {
    _syncSubscription?.cancel();
    scroll.dispose();
    input.dispose();
    super.dispose();
  }

  Future<void> _remember(List<String> candidates) async {
    if (candidates.isEmpty || !conversations.current) return;
    try {
      final profile = await memory.load();
      if (!profile.memoryEnabled) return;
      for (final candidate in candidates) {
        await memory.addMemory(candidate);
      }
    } catch (_) {
      /* Reply is already displayed; local data stays available. */
    }
  }

  Future<void> chooseIntent(String intent) async {
    setState(() => showIntent = false);
    await send(intent);
  }

  Future<void> _rewardEvent(String phase) async {
    try {
      await rewardOpen;
      final id = conversation?.id;
      if (id != null && conversations.current) await rewards.report(id, phase);
    } catch (_) {}
  }

  Future<void> finishSession() async {
    if (typing || opening || messages.isEmpty) return;
    try {
      await _persist(closed: true);
      unawaited(_rewardEvent('finish'));
      if (mounted) setState(() => ended = true);
    } catch (_) {
      if (mounted) setState(() => saveError = 'تعذّر الحفظ. جرّب تاني.');
    }
  }

  static const _topicCodes = {
    'marriage',
    'family',
    'relatives',
    'parenting',
    'relationship',
    'friends',
    'work',
    'money',
    'study',
    'grief',
    'loneliness',
    'self_confidence',
    'future',
    'decision',
    'health_concern',
    'daily_life',
    'other',
  };
  Future<void> completeSession(String mood) async {
    final outcome = mood.contains('زي ما')
        ? 'same'
        : mood.contains('أخف')
        ? 'lighter'
        : mood.contains('أحسن')
        ? 'better'
        : mood.contains('تمام')
        ? 'good'
        : 'skip';
    if (shareThisRun)
      unawaited(
        insights.report(
          runId: insightRunId,
          phase: 'finish',
          beforeMood: beforeMood,
          afterMood: outcome,
          categories: latestCategories
              .where((v) => _topicCodes.contains(v))
              .toList(),
        ),
      );
    try {
      await _persist(mood: mood, closed: true);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: UiText('تعذّر الحفظ. ارجع للمحادثة وحاول تاني.'),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (opening)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (ended) return _MaalishMoment(onDone: completeSession);
    return Directionality(
      textDirection: uiDirection(context),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: AppColors.cream,
          elevation: 0,
          title: Column(
            children: [
              const UiText(
                'معلش',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              UiText(
                safetyMode
                    ? 'معاك بجدية 🤍'
                    : listening
                    ? 'سامع صوتك 🎙️'
                    : typing
                    ? tr(context, 'معلش بيرد…')
                    : 'سامعك 👂',
                style: const TextStyle(fontSize: 12, color: AppColors.text2),
              ),
            ],
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            if (syncPending)
              const Padding(
                padding: EdgeInsets.all(6),
                child: UiText(
                  'محفوظة على الجهاز · في انتظار المزامنة',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            if (saveError != null)
              MaterialBanner(
                content: UiText(saveError!),
                actions: [
                  TextButton(
                    onPressed: () async {
                      try {
                        await _persist();
                      } catch (_) {}
                    },
                    child: const UiText('إعادة الحفظ'),
                  ),
                ],
              ),
            if (safetyMode)
              Container(
                width: double.infinity,
                color: AppColors.red.withValues(alpha: .12),
                padding: const EdgeInsets.all(14),
                child: const UiText(
                  'لو في خطر مباشر عليك أو على شخص تاني، تواصل فورًا مع شخص موثوق أو خدمات الطوارئ المحلية.',
                  textAlign: TextAlign.center,
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: MaalishFace(
                expression: listening ? 'listening' : expression,
                size: 72,
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                itemCount: messages.length + (typing ? 1 : 0),
                itemBuilder: (_, i) {
                  if (typing && i == messages.length) {
                    return Align(
                      alignment: Alignment.centerRight,
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          processingVoice
                              ? tr(context, 'بفهم رسالتك الصوتية…')
                              : streamText.isEmpty
                              ? tr(context, 'معلش بيرد…')
                              : streamText,
                          textDirection: streamText.isEmpty
                              ? uiDirection(context)
                              : contentDirection(streamText),
                          style: const TextStyle(color: AppColors.text2),
                        ),
                      ),
                    );
                  }
                  final m = messages[i];
                  return Align(
                    alignment: m.fromUser
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 310),
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: m.fromUser ? AppColors.blue : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: m.isVoice
                          ? VoiceBubble(
                              key: ValueKey(m.voiceId),
                              voiceId: m.voiceId!,
                              conversationId: conversation?.id,
                              localPath: m.localAudioPath,
                              durationMs: m.durationMs,
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  m.text,
                                  textDirection: contentDirection(m.text),
                                  style: TextStyle(
                                    color: m.fromUser
                                        ? Colors.white
                                        : AppColors.navy,
                                    height: 1.45,
                                  ),
                                ),
                                if (!m.fromUser &&
                                    conversation != null &&
                                    i < conversation!.messages.length)
                                  ReportReplyButton(
                                    conversationId: conversation!.id,
                                    messageId: conversation!.messages[i].id,
                                  ),
                              ],
                            ),
                    ),
                  );
                },
              ),
            ),
            if (requestError != null)
              MaterialBanner(
                content: UiText(requestError!),
                actions: [
                  TextButton(
                    onPressed: typing ? null : _requestReply,
                    child: const UiText('إعادة المحاولة'),
                  ),
                ],
              ),
            if (showIntent && !safetyMode)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children:
                      [
                            'اسمعني بس',
                            'قولّي رأيك',
                            'ساعدني أفكر',
                            'خلينا نهزر عليها',
                          ]
                          .map(
                            (e) => ActionChip(
                              label: UiText(e),
                              onPressed: () => chooseIntent(e),
                              backgroundColor: AppColors.softBlue,
                              side: BorderSide.none,
                            ),
                          )
                          .toList(),
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                12,
                6,
                12,
                MediaQuery.of(context).padding.bottom + 8,
              ),
              child: VoiceComposer(
                enabled:
                    !typing &&
                    !opening &&
                    !moodPrompting &&
                    requestError == null,
                authorize: _authorizeVoice,
                onSend: _sendVoice,
                onRecording: (value) {
                  if (mounted) setState(() => listening = value);
                },
                inputBuilder: (mic) => Row(
                  children: [
                    IconButton(
                      onPressed: typing || listening ? null : finishSession,
                      icon: const Icon(
                        Icons.check_circle_outline_rounded,
                        color: AppColors.green,
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: input,
                        enabled: !typing && !listening && requestError == null,
                        onSubmitted: typing || listening ? null : send,
                        decoration: InputDecoration(
                          hintText: tr(context, 'احكي…'),
                          prefixIcon: mic,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: typing || listening || requestError != null
                          ? null
                          : () => send(input.text),
                      icon: const Icon(
                        Icons.send_rounded,
                        color: AppColors.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MaalishMoment extends StatefulWidget {
  final Future<void> Function(String mood) onDone;
  const _MaalishMoment({required this.onDone});
  @override
  State<_MaalishMoment> createState() => _MaalishMomentState();
}

class _MaalishMomentState extends State<_MaalishMoment> {
  String mood = '';
  bool saving = false;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const MaalishFace(expression: 'comforting', size: 150),
            const SizedBox(height: 30),
            const UiText(
              'يمكن المشكلة لسه موجودة…',
              style: TextStyle(fontSize: 20, color: AppColors.navy),
            ),
            const SizedBox(height: 10),
            const UiText(
              'بس على الأقل طلعت اللي جواك.',
              style: TextStyle(fontSize: 18, color: AppColors.text2),
            ),
            const SizedBox(height: 22),
            const UiText(
              'معلش.',
              style: TextStyle(
                fontSize: 52,
                fontWeight: FontWeight.w900,
                color: AppColors.orange,
              ),
            ),
            const SizedBox(height: 34),
            UiText(
              'بقيت عامل إيه؟',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: ['😣 زي ما أنا', '😐 أخف شوية', '🙂 أحسن', '😌 تمام']
                  .map(
                    (e) => ChoiceChip(
                      selected: mood == e,
                      label: UiText(e),
                      onSelected: (_) => setState(() => mood = e),
                      selectedColor: AppColors.softBlue,
                      side: BorderSide.none,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      setState(() => saving = true);
                      await widget.onDone(mood);
                    },
              child: UiText(
                saving
                    ? 'بحفظ…'
                    : mood.isEmpty
                    ? 'إنهاء من غير تقييم'
                    : 'خلاص كده',
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
