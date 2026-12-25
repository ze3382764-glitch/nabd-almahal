// core/network/api_client.dart
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';

import 'api_endpoints.dart';
import 'api_exception.dart';

typedef ApiMessageCallback = void Function(String message);

typedef ApiAuthLostCallback = void Function();

class ApiClient {
  ApiClient._internal() {
    // كوكي الجلسة في الذاكرة (لا يحتاج نظام ملفات).
    cookieJar = CookieJar();

    dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: const <String, dynamic>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        // نتعامل مع كل رموز الحالة داخل [_unwrap] برسائل عربية موحّدة.
        validateStatus: (int? status) => status != null,
      ),
    );

    // إدارة كوكي الجلسة تلقائيًا (حفظ set-cookie وقراءته في كل طلب).
    dio.interceptors.add(CookieManager(cookieJar));

    // سجلّ الطلبات والاستجابات للتشخيص.
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: false,
        responseBody: true,
        error: true,
      ),
    );
  }

  static final ApiClient _instance = ApiClient._internal();

  factory ApiClient() => _instance;

  /// الكوكي جار المخصّص للجلسة (يُستخدم لتفريغها عند الخروج).
  late final CookieJar cookieJar;

  /// كائن Dio المُهيّأ.
  late final Dio dio;

  // ── خطّافات تسجّلها الطبقة العليا (app.dart) ───────────────────────────────
  /// إظهار رسالة للمستخدم (مثال: 403).
  static ApiMessageCallback? onMessage;

  /// فقدان الجلسة (401): تفريغ الجلسة والانتقال إلى تسجيل الدخول.
  static ApiAuthLostCallback? onUnauthorized;

  // ── الأفعال ────────────────────────────────────────────────────────────────

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => dio.get<dynamic>(path, queryParameters: query));

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) {
    print('🌐 POST: ${ApiEndpoints.baseUrl}$path');
    print('🌐 Body: $body');
    return _send(
      () => dio.post<dynamic>(path, data: body, queryParameters: query),
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    Map<String, dynamic>? query,
  }) => _send(() => dio.put<dynamic>(path, data: body, queryParameters: query));

  Future<dynamic> delete(String path, {Object? body}) =>
      _send(() => dio.delete<dynamic>(path, data: body));

  /// تفريغ كوكي الجلسة (يُستدعى عند تسجيل الخروج أو عند 401).
  Future<void> resetSession() => cookieJar.deleteAll();

  // ── الداخل ─────────────────────────────────────────────────────────────────

  Future<dynamic> _send(Future<Response<dynamic>> Function() run) async {
    try {
      final Response<dynamic> response = await run();
      return _unwrap(response);
    } on DioException catch (error) {
      print('❌ DioException: ${error.type} - ${error.message}');
      print('   URL: ${error.requestOptions.uri}');
      throw _mapError(error);
    }
  }

  /// يفكّ غلاف `{success, data, message}` ويرفع [ApiException] عند الفشل.
  dynamic _unwrap(Response<dynamic> response) {
    final int code = response.statusCode ?? 0;
    final dynamic body = response.data;

    if (code == 401) {
      onUnauthorized?.call();
      throw const ApiException(
        'انتهت الجلسة. سجّل الدخول من جديد.',
        statusCode: 401,
      );
    }
    if (code == 403) {
      onMessage?.call('غير مصرّح لك بهذا الإجراء');
      throw const ApiException('غير مصرّح لك بهذا الإجراء', statusCode: 403);
    }

    if (body is Map) {
      final bool hasSuccess = body.containsKey('success');
      final bool success = body['success'] == true;
      final String? message = body['message']?.toString();

      if (code >= 400 || (hasSuccess && !success)) {
        throw ApiException(
          (message != null && message.isNotEmpty)
              ? message
              : 'تعذّر تنفيذ الطلب. حاول مرة أخرى.',
          statusCode: code,
        );
      }
      return (hasSuccess && body.containsKey('data')) ? body['data'] : body;
    }

    if (code >= 400) {
      throw ApiException('تعذّر تنفيذ الطلب. حاول مرة أخرى.', statusCode: code);
    }
    return body;
  }

  ApiException _mapError(DioException error) {
    final Response<dynamic>? response = error.response;
    if (response != null) {
      final int code = response.statusCode ?? 0;
      if (code == 401) {
        onUnauthorized?.call();
        return const ApiException(
          'انتهت الجلسة. سجّل الدخول من جديد.',
          statusCode: 401,
        );
      }
      if (code == 403) {
        onMessage?.call('غير مصرّح لك بهذا الإجراء');
        return const ApiException('غير مصرّح لك بهذا الإجراء', statusCode: 403);
      }
      return ApiException(
        _messageFrom(response.data) ?? 'تعذّر تنفيذ الطلب. حاول مرة أخرى.',
        statusCode: code,
      );
    }
    // أخطاء الشبكة (لا استجابة من الخادم).
    return ApiException.networkFailure;
  }

  String? _messageFrom(dynamic body) {
    if (body is Map && body['message'] != null) {
      final String message = body['message'].toString();
      return message.isEmpty ? null : message;
    }
    return null;
  }
}
