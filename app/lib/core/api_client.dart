import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:rafiqa_quran/core/json.dart';
import 'package:rafiqa_quran/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// عنوان الخادم. عند بناء APK لجهاز حقيقي مرّري عنوان الخادم المنشور:
/// flutter build apk --dart-define=API_BASE_URL=https://example.com/api
const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:3000/api',
);

/// خطأ موحّد برسالة عربية جاهزة للعرض.
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// نتيجة طلب رمز التحقق. devCode لا يعيده الخادم إلا في وضع التطوير.
class OtpRequestResult {
  const OtpRequestResult({required this.sent, this.devCode});

  final bool sent;
  final String? devCode;
}

/// جلسة دخول ناجحة: رمز JWT وحساب المشتركة.
class SignedInSession {
  const SignedInSession({required this.token, required this.user});

  final String token;
  final AppUser user;
}

/// ردّ «رفيقتي الذكية» مع استهلاك اليوم.
class AiChatReply {
  const AiChatReply({
    required this.conversationId,
    required this.reply,
    this.messagesUsed = 0,
    this.dailyLimit = 0,
  });

  final String conversationId;
  final String reply;
  final int messagesUsed;
  final int dailyLimit;

  int get remaining {
    final int left = dailyLimit - messagesUsed;
    return left < 0 ? 0 : left;
  }
}

/// عميل واجهة رفيقة القرآن: يحفظ رمز الدخول في shared_preferences ويحوّل
/// أخطاء الشبكة والخادم إلى رسائل عربية مفهومة.
class ApiClient {
  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  final http.Client _http;

  static const String _tokenKey = 'rafiqa.jwt.token';
  static const Duration _timeout = Duration(seconds: 20);

  String? _token;

  String? get token => _token;

  bool get isSignedIn => _token != null && _token!.isNotEmpty;

  Map<String, String> get headers => _headers(null);

  Future<void> loadStoredToken() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? stored = prefs.getString(_tokenKey);
    if (stored != null && stored.isNotEmpty) {
      _token = stored;
    }
  }

  Future<void> saveToken(String token) async {
    _token = token;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  Future<void> clearToken() async {
    _token = null;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
  }

  Map<String, String> _headers(String? token) {
    final String? value = token ?? _token;
    return <String, String>{
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json',
      if (value != null && value.isNotEmpty) 'Authorization': 'Bearer $value',
    };
  }

  // --------------------------------------------------------------- الحساب

  /// إرسال رمز تحقق (OTP) إلى رقم الجوال.
  Future<OtpRequestResult> requestOtp(String phone) async {
    final dynamic data = await _send(
      'POST',
      '/auth/request-otp',
      body: <String, dynamic>{'phone': phone},
    );
    final Map<String, dynamic> map = mapOrEmpty(data);
    return OtpRequestResult(
      sent: boolOr(map['sent'], true),
      devCode: textOrNull(map['devCode']),
    );
  }

  /// التحقق من الرمز: يعيد رمز الجلسة ويحفظه في shared_preferences.
  Future<SignedInSession> verifyOtp(String phone, String code) async {
    final dynamic data = await _send(
      'POST',
      '/auth/verify-otp',
      body: <String, dynamic>{'phone': phone, 'code': code},
    );
    final Map<String, dynamic> map = mapOrEmpty(data);
    final String? token = textOrNull(map['token']);
    if (token == null) {
      throw const ApiException('لم يصل رمز الدخول من الخادم. حاولي مرّة أخرى.');
    }
    await saveToken(token);
    return SignedInSession(token: token, user: AppUser.fromJson(mapOrEmpty(map['user'])));
  }

  /// حساب المشتركة الحالية (GET /auth/me).
  Future<AppUser> me([String? token]) async {
    final dynamic data = await _send('GET', '/auth/me', token: token);
    return AppUser.fromJson(mapOrEmpty(data));
  }

  /// الملف الكامل مع الإنجازات والعدادات (GET /users/me).
  Future<UserProfile> profile([String? token]) async {
    final dynamic data = await _send('GET', '/users/me', token: token);
    return UserProfile.fromJson(mapOrEmpty(data));
  }

  // ------------------------------------------------------- طلبات التسميع

  /// الطلبات المتاحة (GET /requests).
  Future<List<RecitationRequest>> listRequests([String? token]) async {
    final dynamic data = await _send('GET', '/requests', token: token);
    return mapList(data)
        .map((Map<String, dynamic> item) => RecitationRequest.fromJson(item))
        .toList(growable: false);
  }

  /// إنشاء طلب تسميع جديد (POST /requests).
  Future<RecitationRequest> createRequest({
    required String type,
    required String mediaMode,
    required int sura,
    required int ayahFrom,
    required int ayahTo,
    DateTime? scheduledAt,
    String? token,
  }) async {
    final dynamic data = await _send(
      'POST',
      '/requests',
      token: token,
      body: <String, dynamic>{
        'type': type,
        'mediaMode': mediaMode,
        'sura': sura,
        'ayahFrom': ayahFrom,
        'ayahTo': ayahTo,
        if (scheduledAt != null) 'scheduledAt': scheduledAt.toUtc().toIso8601String(),
      },
    );
    return RecitationRequest.fromJson(mapOrEmpty(data));
  }

  /// قبول طلب تسميع (POST /requests/:id/accept).
  Future<RecitationRequest> acceptRequest(String id, {String? token}) async {
    final dynamic data = await _send('POST', '/requests/$id/accept', token: token);
    return RecitationRequest.fromJson(mapOrEmpty(data));
  }

  // -------------------------------------------------------------- الحلقات

  /// الحلقات المتاحة (GET /halaqa).
  Future<List<Halaqa>> listHalaqat([String? token]) async {
    final dynamic data = await _send('GET', '/halaqa', token: token);
    return mapList(data)
        .map((Map<String, dynamic> item) => Halaqa.fromJson(item))
        .toList(growable: false);
  }

  /// تفاصيل حلقة مع كشف الأعضاء (GET /halaqa/:id).
  Future<HalaqaDetail> halaqaDetail(String id, {String? token}) async {
    final dynamic data = await _send('GET', '/halaqa/$id', token: token);
    return HalaqaDetail.fromJson(mapOrEmpty(data));
  }

  /// الانضمام إلى حلقة (POST /halaqa/:id/join) — يرفض الخادم عند بلوغ ١٠ متعلمات.
  Future<void> joinHalaqa(String id, {String? token}) async {
    await _send('POST', '/halaqa/$id/join', token: token);
  }

  // ------------------------------------------------------------- الذكاء

  /// محادثة «رفيقتي الذكية» (POST /ai/chat).
  Future<AiChatReply> aiChat(
    String text, {
    String? token,
    String? conversationId,
  }) async {
    final dynamic data = await _send(
      'POST',
      '/ai/chat',
      token: token,
      body: <String, dynamic>{
        'message': text,
        if (conversationId != null && conversationId.isNotEmpty)
          'conversationId': conversationId,
      },
    );
    final Map<String, dynamic> map = mapOrEmpty(data);
    final Map<String, dynamic> usage = mapOrEmpty(map['usage']);
    return AiChatReply(
      conversationId: textOr(map['conversationId'], conversationId ?? ''),
      reply: textOr(
        map['reply'],
        'لم يصل ردّ من رفيقتي الذكية. حاولي مرّة أخرى.',
      ),
      messagesUsed: intOr(usage['messagesUsed'], 0),
      dailyLimit: intOr(usage['dailyLimit'], 0),
    );
  }

  // ------------------------------------------------------------ الشبكة

  Future<dynamic> _send(
    String method,
    String path, {
    Object? body,
    String? token,
  }) async {
    final Uri uri = Uri.parse('$apiBaseUrl$path');
    final Map<String, String> requestHeaders = _headers(token);
    final String? payload = body == null ? null : jsonEncode(body);

    http.Response response;
    try {
      if (method == 'GET') {
        response = await _http.get(uri, headers: requestHeaders).timeout(_timeout);
      } else if (method == 'PATCH') {
        response = await _http
            .patch(uri, headers: requestHeaders, body: payload)
            .timeout(_timeout);
      } else {
        response = await _http
            .post(uri, headers: requestHeaders, body: payload)
            .timeout(_timeout);
      }
    } on TimeoutException {
      throw const ApiException('انتهت مهلة الاتصال. تحقّقي من الشبكة وحاولي مرّة أخرى.');
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException('تعذّر الاتصال بالخادم. تحقّقي من الإنترنت وحاولي مرّة أخرى.');
    }

    final String raw = utf8.decode(response.bodyBytes, allowMalformed: true);
    dynamic decoded;
    if (raw.trim().isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } on FormatException {
        decoded = null;
      }
    }

    final int status = response.statusCode;
    if (status >= 200 && status < 300) {
      return decoded;
    }
    throw ApiException(_messageFor(status), statusCode: status);
  }

  static String _messageFor(int status) {
    switch (status) {
      case 400:
        return 'البيانات المُرسلة غير مكتملة أو غير صحيحة.';
      case 401:
        return 'انتهت جلستك. سجّلي الدخول من جديد.';
      case 403:
        return 'لا تملكين صلاحية لهذا الإجراء.';
      case 404:
        return 'لم نجد هذا العنصر، قد يكون حُذف.';
      case 409:
        return 'لا يمكن إتمام العملية الآن: الطلب لم يعد متاحاً أو الحلقة مكتملة.';
      case 429:
        return 'بلغتِ الحدّ المسموح لهذا اليوم. حاولي لاحقاً.';
      default:
        if (status >= 500) {
          return 'حدث خطأ في الخادم. حاولي بعد قليل.';
        }
        return 'تعذّر إتمام الطلب. حاولي مرّة أخرى.';
    }
  }
}
