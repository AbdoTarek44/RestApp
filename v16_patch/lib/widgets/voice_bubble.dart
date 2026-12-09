import 'package:maalish_app/localization/app_language.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../services/voice_service.dart';

class VoiceBubble extends StatefulWidget {
  final String voiceId;
  final String? conversationId, localPath;
  final int durationMs;
  const VoiceBubble({
    super.key,
    required this.voiceId,
    required this.durationMs,
    this.conversationId,
    this.localPath,
  });
  @override
  State<VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<VoiceBubble> {
  static AudioPlayer? active;
  final player = AudioPlayer(), voice = VoiceService();
  bool loaded = false, busy = false;
  String? error;
  Future<void> toggle() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      if (!voice.current) return;
      if (!loaded) {
        final path = widget.conversationId == null
            ? widget.localPath!
            : await voice.playable(
                widget.conversationId!,
                widget.voiceId,
                widget.localPath,
              );
        await player.setFilePath(path);
        loaded = true;
      }
      if (player.playing) {
        await player.pause();
      } else {
        if (active != player) await active?.pause();
        active = player;
        if (player.processingState == ProcessingState.completed)
          await player.seek(Duration.zero);
        unawaited(player.play());
      }
      error = null;
    } catch (_) {
      error = 'التسجيل مش متاح؛ جرّب تاني.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    if (active == player) active = null;
    unawaited(player.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 260,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StreamBuilder<PlayerState>(
          stream: player.playerStateStream,
          builder: (context, snapshot) => Row(
            children: [
              IconButton(
                onPressed: busy ? null : toggle,
                tooltip: tr(context, 'تشغيل أو إيقاف الفويس'),
                icon: Icon(
                  snapshot.data?.playing == true &&
                          snapshot.data?.processingState !=
                              ProcessingState.completed
                      ? Icons.pause
                      : Icons.play_arrow,
                ),
              ),
              const Icon(Icons.graphic_eq),
              const SizedBox(width: 8),
              const Expanded(child: UiText('رسالة صوتية')),
              UiText(
                '${widget.durationMs ~/ 60000}:${((widget.durationMs ~/ 1000) % 60).toString().padLeft(2, '0')}',
              ),
            ],
          ),
        ),
        if (loaded)
          StreamBuilder<Duration>(
            stream: player.positionStream,
            builder: (context, snapshot) => Slider(
              value: (snapshot.data?.inMilliseconds ?? 0).toDouble().clamp(
                0,
                (player.duration?.inMilliseconds ?? widget.durationMs)
                    .toDouble(),
              ),
              max: (player.duration?.inMilliseconds ?? widget.durationMs)
                  .toDouble()
                  .clamp(1, double.infinity),
              onChanged: (value) =>
                  player.seek(Duration(milliseconds: value.round())),
            ),
          ),
        if (error != null) UiText(error!, style: const TextStyle(fontSize: 12)),
      ],
    ),
  );
}
