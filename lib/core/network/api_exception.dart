// core/network/api_exception.dart

/// استثناء الشبكة الموحّد للتطبيق.
///
/// يحمل دائمًا رسالة عربية جاهزة للعرض للمستخدم (تأتي من الخادم عند توفّرها)،
/// ورمز الحالة HTTP الاختياري (401، 403، 422 ...).
class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  /// رسالة عربية جاهزة للعرض.
  final String message;

  /// رمز حالة HTTP إن وُجد.
  final int? statusCode;

  /// خطأ انقطاع الاتصال بالخادم (رسالة موحّدة).
  static const ApiException networkFailure = ApiException(
    'تعذر الاتصال بالخادم. تأكد من تشغيل الخادم',
  );

  @override
  String toString() => message;
}
