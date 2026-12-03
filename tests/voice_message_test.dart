import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:maalish_app/models/chat_message.dart';
import 'package:maalish_app/models/conversation.dart';
import 'package:maalish_app/services/conversation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('voice stays a voice message through local restart, transcript is internal context', () async {
    final service = ConversationService(), id = serviceId();
    final message = ChatMessage(
      text: 'رسالة صوتية',
      fromUser: true,
      voiceId: id,
      localAudioPath: 'private.m4a',
      durationMs: 1500,
    ).transcribed('أنا مضغوط من الشغل');
    final now = DateTime.now();
    final conversation = Conversation(
      id: service.newId(),
      title: 'فويس',
      preview: 'رسالة صوتية',
      createdAt: now,
      lastMessageAt: now,
      messages: [SavedMessage(id, message)],
    );
    await service.store(conversation, conversation.messages);
    final restored = (await ConversationService().open(conversation.id))
        .messages
        .single;
    expect(restored.id, id);
    expect(restored.message.isVoice, true);
    expect(restored.message.text, 'رسالة صوتية');
    expect(restored.message.contextText, 'أنا مضغوط من الشغل');
    expect(restored.message.durationMs, 1500);
  });
  test('pending voice is retained with stable ID and becomes ready after transcription', () async {
    final id = serviceId();
    final pending = SavedMessage(
      id,
      ChatMessage(
        text: 'رسالة صوتية',
        fromUser: true,
        voiceId: id,
        durationMs: 2000,
      ),
    );
    final loaded = SavedMessage.fromJson(pending.toJson());
    expect(loaded.message.voiceReady, false);
    expect(loaded.message.contextText, isEmpty);
    final completed = SavedMessage(
      loaded.id,
      loaded.message.transcribed('تكملة'),
    );
    expect(completed.id, id);
    expect(completed.message.voiceReady, true);
  });
}

String serviceId() => ConversationService().newId();
