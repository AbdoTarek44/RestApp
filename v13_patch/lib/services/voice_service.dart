import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'auth_service.dart';
import 'ai_service.dart';

class VoiceService {
  static final _erased = <String>{};
  final String uid;
  VoiceService() : uid = AuthService().currentUser?.uid ?? 'local';
  bool get current =>
      !_erased.contains(uid) &&
      (AuthService().currentUser?.uid ?? 'local') == uid;
  Future<Directory> _directory() async {
    final root = await getApplicationSupportDirectory();
    final user = base64Url.encode(utf8.encode(uid)).replaceAll('=', '');
    return Directory('${root.path}/voice/$user').create(recursive: true);
  }

  Future<String> path(String id) async {
    if (!RegExp(r'^[A-Za-z0-9]{20,40}$').hasMatch(id))
      throw StateError('Invalid audio ID');
    return '${(await _directory()).path}/$id.m4a';
  }

  Future<http.Response> _request(
    String method,
    String cid, {
    String? id,
    List<int>? bytes,
    int? duration,
  }) async {
    if (!current) throw StateError('Account changed');
    final token = await AuthService().idToken().timeout(
      const Duration(seconds: 6),
    );
    if (!current) throw StateError('Account changed');
    final client = http.Client();
    try {
      final request = http.Request(
        method,
        Uri.parse(AiService.buildApiUrl)
            .replace(path: '/voice/$cid${id == null ? '' : '/$id'}'),
      );
      request.headers['Authorization'] = 'Bearer $token';
      if (bytes != null) {
        request.headers['Content-Type'] = 'audio/mp4';
        request.headers['x-duration-ms'] = '$duration';
        request.bodyBytes = bytes;
      }
      return await (() async {
        return http.Response.fromStream(await client.send(request));
      })().timeout(const Duration(seconds: 40));
    } finally {
      client.close();
    }
  }

  Future<String> upload(
    String cid,
    String id,
    String localPath,
    int duration,
  ) async {
    final bytes = await File(await path(id)).readAsBytes();
    if (bytes.length > 560000)
      throw StateError('التسجيل كبير؛ سجّل رسالة أقصر.');
    final response = await _request(
      'POST',
      cid,
      id: id,
      bytes: bytes,
      duration: duration,
    );
    if (!current) throw StateError('Account changed');
    if (response.statusCode != 200)
      throw StateError('تعذّر إرسال الفويس. التسجيل محفوظ؛ جرّب تاني.');
    final transcript = (jsonDecode(response.body) as Map)['transcript'];
    if (transcript is! String || transcript.isEmpty)
      throw StateError('التسجيل مش واضح.');
    return transcript;
  }

  Future<String> playable(String cid, String id, String? localPath) async {
    final destination = await path(id);
    // A serialized path is never trusted outside this account's audio folder.
    if (await File(destination).exists()) return destination;
    final response = await _request('GET', cid, id: id);
    if (!current ||
        response.statusCode != 200 ||
        response.bodyBytes.length > 560000)
      throw StateError('Audio unavailable');
    await File(destination).writeAsBytes(response.bodyBytes, flush: true);
    if (!current) {
      await remove(id);
      throw StateError('Account changed');
    }
    return destination;
  }

  Future<void> remove(String id) async {
    final file = File(await path(id));
    if (await file.exists()) await file.delete();
  }

  Future<void> deleteConversation(String cid) async {
    final response = await _request('DELETE', cid);
    if (response.statusCode != 200) throw StateError('Audio deletion pending');
  }

  Future<void> clearLocal() async {
    _erased.add(uid);
    final dir = await _directory();
    await dir.delete(recursive: true);
  }
}
