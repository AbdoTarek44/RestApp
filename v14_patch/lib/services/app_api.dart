import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'auth_service.dart';
import 'ai_service.dart';

class AppApiError implements Exception {
  final String message, code;
  final int status;
  AppApiError(this.message, {this.code = '', this.status = 0});
}

class AppApi {
  static final _retired=<String>{};
  static void retire(String uid)=>_retired.add(uid);
  final String? uid;
  AppApi() : uid = AuthService().currentUser?.uid;
  bool get current => uid != null && !_retired.contains(uid) && AuthService().currentUser?.uid == uid;
  Future<Map<String, dynamic>> call(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    if (!current)
      throw AppApiError(
        'سجّل الدخول عشان تكمل.',
        code: 'authentication_required',
        status: 401,
      );
    final client = http.Client();
    try {
      final token = await AuthService().idToken().timeout(
        const Duration(seconds: 6),
      );
      if (!current) throw AppApiError('الحساب اتغير. افتح الصفحة من جديد.');
      final request =
          http.Request(
              body == null ? 'GET' : 'POST',
              Uri.parse(AiService.buildApiUrl).replace(path: path),
            )
            ..headers.addAll({
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            });
      if (body != null) request.body = jsonEncode(body);
      final response = await (() async => http.Response.fromStream(
        await client.send(request),
      ))().timeout(const Duration(seconds: 20));
      if (!current) throw AppApiError('الحساب اتغير. افتح الصفحة من جديد.');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      if (response.statusCode < 200 || response.statusCode >= 300)
        throw AppApiError(
          data['error']?.toString() ?? 'تعذّر تنفيذ الطلب.',
          code: data['code']?.toString() ?? '',
          status: response.statusCode,
        );
      return data;
    } on AppApiError {
      rethrow;
    } catch (_) {
      throw AppApiError('الاتصال مش متاح دلوقتي. جرّب تاني.');
    } finally {
      client.close();
    }
  }
}
