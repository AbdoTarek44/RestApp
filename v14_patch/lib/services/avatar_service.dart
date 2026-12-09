import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/avatar_face.dart';
import 'app_api.dart';

class AvatarService {
  final api = AppApi();
  String get key => '${api.uid}:avatar_v14';
  Future<String> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(key), local = saved ?? avatarChoices.first.id;
    if (prefs.getBool('$key:dirty') == true) {
      try {
        await api.call('/profile/avatar', body: {'avatarId': local});
        if (api.current && prefs.getString(key) == local)
          await prefs.setBool('$key:dirty', false);
      } catch (_) {}
      return local;
    }
    try {
      final data = await api.call('/profile/avatar'),
          id = data['avatarId'] as String;
      if (api.current &&
          prefs.getString(key) == saved &&
          prefs.getBool('$key:dirty') != true) {
        await prefs.setString(key, avatarById(id).id);
        return avatarById(id).id;
      }
    } catch (_) {}
    return local;
  }

  Future<void> save(String id) async {
    if (!api.current || !avatarChoices.any((avatar) => avatar.id == id))
      throw StateError('Invalid avatar');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, id);
    await prefs.setBool('$key:dirty', true);
    try {
      await api.call('/profile/avatar', body: {'avatarId': id});
      if (api.current && prefs.getString(key) == id)
        await prefs.setBool('$key:dirty', false);
    } catch (_) {
      /* Local selection remains available for retry. */
    }
  }
}
