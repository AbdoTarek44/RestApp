import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/app_api.dart';
import '../services/rewards_service.dart';
import '../services/conversation_service.dart';

// Only foreground elapsed seconds and opaque session/install IDs are reported.
// The outbox is account scoped and acknowledgements remove exact event IDs.
class UsageTracker extends StatefulWidget {
  final Widget child;
  const UsageTracker({super.key, required this.child});
  @override
  State<UsageTracker> createState() => _UsageTrackerState();
}

class _UsageTrackerState extends State<UsageTracker>
    with WidgetsBindingObserver {
  final api = AppApi();
  Timer? timer;
  Stopwatch? clock;
  String? installId, sessionId;
  int seq = 0, lastMs = 0;
  Future<void> edits = Future.value();
  bool draining = false, disposed = false;
  String get key => '${api.uid}:usage_outbox_v14';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    init();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    if (disposed || !api.current) return;
    installId =
        prefs.getString('${api.uid}:installation_id_v14') ??
        ConversationService().newId();
    await prefs.setString('${api.uid}:installation_id_v14', installId!);
    if (!disposed &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed)
      begin();
    unawaited(drain());
    unawaited(RewardsService().retry());
  }

  void begin() {
    if (disposed || !api.current || installId == null || clock != null) return;
    sessionId = ConversationService().newId();
    seq = 0;
    lastMs = 0;
    clock = Stopwatch()..start();
    append(0);
    timer = Timer.periodic(const Duration(seconds: 30), (_) => capture());
  }

  void capture() {
    if (clock == null || !api.current) return;
    final now = clock!.elapsedMilliseconds,
        seconds = ((now - lastMs) ~/ 1000).clamp(0, 60);
    if (seconds == 0) return;
    lastMs = now;
    seq++;
    append(seconds);
  }

  void pause() {
    capture();
    timer?.cancel();
    timer = null;
    clock?.stop();
    clock = null;
  }

  void append(int seconds) {
    final event = {
      'installId': installId,
      'sessionId': sessionId,
      'seq': seq,
      'seconds': seconds,
      'version': '0.15.0+16',
    };
    unawaited(
      edit((events) {
        events.add(event);
        while (events.length > 200) {
          final oldest = events.first['sessionId'];
          events.removeWhere((row) => row['sessionId'] == oldest);
        }
        return events;
      }).then((_) => drain()),
    );
  }

  Future<void> edit(List<dynamic> Function(List<dynamic>) update) {
    final next = edits.catchError((_) {}).then((_) async {
      if (!api.current) return;
      final prefs = await SharedPreferences.getInstance();
      final events = jsonDecode(prefs.getString(key) ?? '[]') as List<dynamic>;
      await prefs.setString(key, jsonEncode(update(events)));
    });
    edits = next;
    return next;
  }

  Future<void> drain() async {
    if (draining || !api.current) return;
    draining = true;
    try {
      while (api.current) {
        await edits;
        final prefs = await SharedPreferences.getInstance(),
            events = jsonDecode(prefs.getString(key) ?? '[]') as List;
        if (events.isEmpty) break;
        final event = Map<String, dynamic>.from(events.first as Map);
        try {
          await api.call('/metrics/usage', body: event);
        } on AppApiError catch (error) {
          if (error.code == 'usage_sequence_gap') {
            await edit(
              (rows) => rows
                  .where((row) => row['sessionId'] != event['sessionId'])
                  .toList(),
            );
            continue;
          }
          break;
        }
        await edit(
          (rows) => rows
              .where(
                (row) =>
                    row['sessionId'] != event['sessionId'] ||
                    row['seq'] != event['seq'],
              )
              .toList(),
        );
      }
    } catch (_) {
      /* Metrics never block chat; the outbox retries on foreground ticks. */
    } finally {
      draining = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed)
      begin();
    else
      pause();
  }

  @override
  void dispose() {
    pause();
    disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
