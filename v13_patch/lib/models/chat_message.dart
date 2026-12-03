class ChatMessage {
  final String text;
  final bool fromUser;
  final DateTime createdAt;
  final String? voiceId, localAudioPath, voiceTranscript;
  final int durationMs;
  ChatMessage({
    required this.text,
    required this.fromUser,
    DateTime? createdAt,
    this.voiceId,
    this.localAudioPath,
    this.voiceTranscript,
    this.durationMs = 0,
  }) : createdAt = createdAt ?? DateTime.now();
  bool get isVoice => voiceId != null;
  bool get voiceReady => !isVoice || (voiceTranscript?.isNotEmpty ?? false);
  String get contextText => isVoice ? (voiceTranscript ?? '') : text;
  ChatMessage transcribed(String value) => ChatMessage(
    text: text,
    fromUser: fromUser,
    createdAt: createdAt,
    voiceId: voiceId,
    localAudioPath: localAudioPath,
    durationMs: durationMs,
    voiceTranscript: value,
  );
}
