import 'package:maalish_app/localization/app_language.dart';

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/voice_service.dart';
import '../services/conversation_service.dart';
import 'voice_bubble.dart';

// Releasing while permission or native start is pending must never leave a
// hidden microphone running. The pointer state is checked after every await.
class VoiceComposer extends StatefulWidget {
  final bool enabled, initiallyVisible;
  final Widget Function(Widget mic)? inputBuilder;
  final Future<bool> Function() authorize;
  final Future<void> Function(String id, String path, int duration) onSend;
  final ValueChanged<bool> onRecording;
  const VoiceComposer({
    super.key,
    required this.enabled,
    required this.authorize,
    required this.onSend,
    required this.onRecording,
    this.initiallyVisible = false,
    this.inputBuilder,
  });
  @override
  State<VoiceComposer> createState() => _VoiceComposerState();
}

class _VoiceComposerState extends State<VoiceComposer>
    with WidgetsBindingObserver {
  final recorder = AudioRecorder();
  final voice = VoiceService();
  bool held = false,
      starting = false,
      recording = false,
      locked = false,
      stopping = false,
      sending = false;
  Offset? origin;
  String? id, path, error;
  int duration = 0;
  Timer? timer;
  Stopwatch clock = Stopwatch();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      held = false;
      if (recording) unawaited(stop());
    }
  }

  Future<bool> consent() async {
    final prefs = await SharedPreferences.getInstance(),
        key = '${voice.uid}:voice_disclosure_v13';
    if (prefs.getBool(key) == true) return true;
    if (!mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const UiText('الرسائل الصوتية'),
        content: const UiText(
          'هنستخدم الميكروفون لما تبدأ التسجيل. الفويس بيتحفظ في حسابك، وبيتبعث لخدمة ذكاء اصطناعي لفهمه والرد عليه. تفريغ الصوت بيُحفظ داخليًا ضمن المحادثة، لكن اللي هيظهر لك رسالة صوتية. حذف الفضفضة أو الحساب بيحذف تسجيلاتها كمان.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const UiText('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const UiText('موافق'),
          ),
        ],
      ),
    );
    if (accepted == true) await prefs.setBool(key, true);
    return accepted == true;
  }

  Future<void> start() async {
    if (!widget.enabled || starting || recording || path != null || sending)
      return;
    starting = true;
    error = null;
    try {
      if (!await widget.authorize() || !mounted || !voice.current) return;
      if (!await consent() || !mounted || !voice.current) return;
      if (!await recorder.hasPermission())
        throw StateError('اسمح بالميكروفون من إعدادات التطبيق عشان تسجّل.');
      // System dialogs consumed the original press: ask for a fresh hold.
      if (!held || !mounted) return;
      id = ConversationService().newId();
      final destination = await voice.path(id!);
      if (!held || !mounted) return;
      await recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 16000,
          bitRate: 48000,
          numChannels: 1,
        ),
        path: destination,
      );
      if (!held || !mounted || !voice.current) {
        await recorder.cancel();
        return;
      }
      clock = Stopwatch()..start();
      recording = true;
      widget.onRecording(true);
      timer = Timer.periodic(const Duration(milliseconds: 200), (_) {
        if (!mounted) return;
        setState(() => duration = clock.elapsedMilliseconds);
        if (duration >= 90000) unawaited(stop());
      });
    } catch (_) {
      if (mounted)
        error = 'تعذّر بدء التسجيل. اتأكد من إذن الميكروفون وجرّب تاني.';
    } finally {
      starting = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> stop({bool discard = false, bool autoSend = false}) async {
    held = false;
    if (stopping || !recording) return;
    stopping = true;
    timer?.cancel();
    clock.stop();
    duration = clock.elapsedMilliseconds.clamp(0, 90000);
    try {
      final result = await recorder.stop();
      recording = false;
      locked = false;
      if (mounted) widget.onRecording(false);
      if (result == null ||
          discard ||
          duration < 500 ||
          !voice.current ||
          !mounted) {
        if (result != null && await File(result).exists())
          await File(result).delete();
        path = null;
        id = null;
      } else {
        path = result;
        if (autoSend) await send();
      }
    } catch (_) {
      await recorder.cancel().catchError((_) {});
      timer?.cancel();
      if (mounted) widget.onRecording(false);
      error = 'تعذّر إيقاف التسجيل؛ جرّب تسجيله من جديد.';
      recording = false;
    } finally {
      stopping = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> discard() async {
    if (id != null) await voice.remove(id!);
    if (mounted)
      setState(() {
        path = null;
        id = null;
        error = null;
        duration = 0;
      });
  }

  Future<void> send() async {
    if (path == null || id == null || sending) return;
    setState(() => sending = true);
    try {
      await widget.onSend(id!, path!, duration);
      if (mounted)
        setState(() {
          path = null;
          id = null;
          duration = 0;
        });
    } catch (_) {
      if (mounted)
        setState(() => error = 'التسجيل محفوظ هنا. جرّب الإرسال تاني.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  void dispose() {
    held = false;
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    // record serializes platform calls, including a late start, before disposal.
    unawaited(
      (recording || starting ? recorder.cancel() : Future<void>.value())
          .then((_) => recorder.dispose())
          .catchError((_) {}),
    );
    if (path != null && id != null && !sending) unawaited(voice.remove(id!));
    super.dispose();
  }

  Widget _input(Widget mic) => widget.inputBuilder?.call(mic) ?? mic;

  @override
  Widget build(BuildContext context) {
    if (path != null)
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VoiceBubble(localPath: path, voiceId: id!, durationMs: duration),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: sending ? null : discard,
                child: const UiText('إلغاء'),
              ),
              FilledButton.icon(
                onPressed: sending ? null : send,
                icon: const Icon(Icons.send),
                label: UiText(sending ? 'بحفظ…' : 'إرسال الفويس'),
              ),
            ],
          ),
          if (error != null) UiText(error!),
        ],
      );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (recording)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(locked ? Icons.lock : Icons.mic, color: Colors.red),
              UiText(
                ' ${(duration / 1000).floor()} ث · ${locked ? 'التسجيل مقفول' : 'اسحب لفوق للقفل'}',
              ),
              if (locked)
                IconButton(
                  onPressed: () => stop(autoSend: true),
                  icon: const Icon(Icons.send),
                  tooltip: tr(context, 'إرسال الفويس'),
                ),
              if (locked)
                IconButton(
                  onPressed: () => stop(),
                  icon: const Icon(Icons.stop_circle),
                  tooltip: tr(context, 'إيقاف ومعاينة'),
                ),
              TextButton(
                onPressed: () => stop(discard: true),
                child: const UiText('إلغاء'),
              ),
            ],
          ),
        _input(
          Listener(
            key: const Key('voice-record'),
            onPointerDown: (event) {
              if (starting || recording || !widget.enabled) return;
              held = true;
              origin = event.position;
              unawaited(start());
            },
            onPointerMove: (event) {
              if (!recording || !held || origin == null) return;
              if (event.position.dy - origin!.dy < -65) {
                setState(() => locked = true);
              }
              if (!locked && (event.position.dx - origin!.dx).abs() > 110)
                unawaited(stop(discard: true));
            },
            onPointerUp: (_) {
              held = false;
              if (recording && !locked) unawaited(stop(autoSend: true));
            },
            onPointerCancel: (_) {
              held = false;
              if (recording) unawaited(stop());
            },
            child: Semantics(
              label: tr(
                context,
                'اضغط باستمرار للتسجيل، اترك للإرسال، اسحب لأعلى للقفل',
              ),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: recording ? Colors.red.shade100 : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: starting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        recording ? Icons.mic : Icons.mic_none_rounded,
                        color: recording ? Colors.red : null,
                      ),
              ),
            ),
          ),
        ),
        if (widget.initiallyVisible && !recording)
          const UiText(
            'اسحب لفوق أثناء التسجيل للقفل · الحد الأقصى دقيقة ونصف',
            style: TextStyle(fontSize: 11),
          ),
        if (error != null)
          UiText(error!, style: const TextStyle(color: Colors.red)),
      ],
    );
  }
}
