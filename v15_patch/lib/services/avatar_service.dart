import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/avatar_face.dart';
import 'app_api.dart';

class AvatarCollection {
  final String selected;
  final Set<String> earned;
  final Map<String, dynamic> progress;
  final List<Map<String, dynamic>> rules;
  final bool selectedOnce;
  const AvatarCollection({
    required this.selected,
    required this.earned,
    required this.progress,
    required this.rules,
    required this.selectedOnce,
  });
  bool owns(String id) => avatarChoices.any(
    (c) => c.id == id && (c.tier == 'starter' || earned.contains(id)),
  );
  factory AvatarCollection.fromJson(Map<String, dynamic> data) =>
      AvatarCollection(
        selected: avatarById(data['avatarId']?.toString() ?? '').id,
        earned: ((data['earned'] as List?) ?? [])
            .map((x) => x.toString())
            .toSet(),
        progress: Map<String, dynamic>.from(data['progress'] as Map? ?? {}),
        rules: ((data['rules'] as List?) ?? [])
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList(),
        selectedOnce: data['selectedOnce'] == true,
      );
  factory AvatarCollection.empty() => AvatarCollection(
    selected: avatarChoices.first.id,
    earned: {},
    progress: {},
    rules: avatarChoices
        .where((c) => c.tier == 'reward')
        .map(
          (c) => <String, dynamic>{
            'id': c.id,
            'metric': c.metric,
            'threshold': c.threshold,
            'enabled': true,
          },
        )
        .toList(),
    selectedOnce: false,
  );
}

class AvatarService {
  final api = AppApi();
  String get key => '${api.uid}:avatar_v15';
  String get cacheKey => '${api.uid}:rewards_v15';
  Future<AvatarCollection> loadCollection() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key);
    Map<String, dynamic>? data;
    try {
      final raw = prefs.getString(cacheKey);
      if (raw != null) data = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {}
    try {
      final fresh = await api.call('/rewards/refresh', body: {});
      if (api.current) {
        data = fresh;
        await prefs.setString(cacheKey, jsonEncode(fresh));
        final local = prefs.getString(key);
        if (prefs.getBool('$key:dirty') == true && local != null) {
          final current = AvatarCollection.fromJson(fresh);
          if (current.owns(local)) {
            await api.call('/profile/avatar', body: {'avatarId': local});
            data['avatarId'] = local;
            data['selectedOnce'] = true;
            await prefs.setBool('$key:dirty', false);
            await prefs.setString(cacheKey, jsonEncode(data));
          } else {
            await prefs.setBool('$key:dirty', false);
            await prefs.setString(key, current.selected);
          }
        } else if (prefs.getString(key) == saved) {
          await prefs.setString(key, AvatarCollection.fromJson(fresh).selected);
        }
      }
    } catch (_) {}
    final parsed = data == null
        ? AvatarCollection.empty()
        : AvatarCollection.fromJson(data);
    final local = prefs.getString(key);
    return AvatarCollection(
      selected: local != null && parsed.owns(local)
          ? avatarById(local).id
          : parsed.selected,
      earned: parsed.earned,
      progress: parsed.progress,
      rules: parsed.rules,
      selectedOnce: parsed.selectedOnce || prefs.getBool('$key:chosen') == true,
    );
  }

  Future<String> load() async => (await loadCollection()).selected;
  Future<void> save(String id) async {
    if (!api.current || !avatarChoices.any((a) => a.id == id))
      throw StateError('Invalid avatar');
    final prefs = await SharedPreferences.getInstance();
    AvatarCollection collection = AvatarCollection.empty();
    try {
      collection = AvatarCollection.fromJson(
        jsonDecode(prefs.getString(cacheKey) ?? '{}') as Map<String, dynamic>,
      );
    } catch (_) {}
    if (!collection.owns(id)) throw AppApiError('الشخصية لسه مقفولة.');
    try {
      await api.call('/profile/avatar', body: {'avatarId': id});
      if (!api.current) return;
      await prefs.setBool('$key:dirty', false);
    } on AppApiError catch (e) {
      if (e.status == 403 || e.status == 400) rethrow;
      await prefs.setBool('$key:dirty', true);
    }
    if (!api.current) return;
    await prefs.setString(key, id);
    await prefs.setBool('$key:chosen', true);
  }
}
