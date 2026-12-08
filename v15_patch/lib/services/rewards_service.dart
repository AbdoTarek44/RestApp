import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'app_api.dart';
import 'conversation_service.dart';

// Reward reports contain only a conversation ID and action, never text/mood.
class RewardsService {
  final api = AppApi();
  static final Map<String, Future<void>> _queues = {};
  String get key => '${api.uid}:reward_outbox_v15';
  Future<void> _serial(Future<void> Function() action) {
    final uid = api.uid ?? 'local';
    final next = (_queues[uid] ?? Future.value()).then((_) => action());
    _queues[uid] = next.catchError((Object _) {});
    return next;
  }

  Future<void> opened(String id) async {
    try {
      if (api.current && await ConversationService().flush(id))
        await api.call(
          '/rewards/event',
          body: {'conversationId': id, 'phase': 'open'},
        );
    } catch (_) {}
  }

  Future<void> report(String id, String phase) => _serial(() async {
    if (!api.current) return;
    final prefs = await SharedPreferences.getInstance();
    List<dynamic> rows = [];
    try {
      rows = jsonDecode(prefs.getString(key) ?? '[]') as List;
    } catch (_) {}
    if (!rows.any((e) => e['conversationId'] == id && e['phase'] == phase)) {
      rows.add({'conversationId': id, 'phase': phase});
      await prefs.setString(key, jsonEncode(rows.take(100).toList()));
    }
    await _drain(prefs);
  });
  Future<void> retry() => _serial(() async {
    if (api.current) await _drain(await SharedPreferences.getInstance());
  });
  Future<void> _drain(SharedPreferences prefs) async {
    List<dynamic> rows = [];
    try {
      rows = jsonDecode(prefs.getString(key) ?? '[]') as List;
    } catch (_) {}
    while (rows.isNotEmpty && api.current) {
      final event = Map<String, dynamic>.from(rows.first as Map);
      try {
        final local = await ConversationService().local(
          event['conversationId'] as String,
        );
        if (local == null || local.deleted) {
          rows.removeAt(0);
          await prefs.setString(key, jsonEncode(rows));
          continue;
        }
        if (!await ConversationService().flush(local.id)) return;
        await api.call('/rewards/event', body: event);
      } on AppApiError catch (e) {
        if (e.status != 400 && e.status != 404) return;
      } catch (_) {
        return;
      }
      if (!api.current) return;
      rows.removeAt(0);
      await prefs.setString(key, jsonEncode(rows));
    }
  }
}
