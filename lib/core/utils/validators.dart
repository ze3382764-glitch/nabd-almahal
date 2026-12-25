// core/utils/validators.dart

/// تحقّقات موحّدة للحقول — كلها تُعيد رسالة عربية أو `null` عند الصحة.
class Validators {
  const Validators._();

  static final RegExp _emailPattern = RegExp(r'^[\w\.\-]+@[\w\-]+(\.[\w\-]+)+$');

  /// حقل مطلوب.
  static String? requiredField(String? value, {String field = 'هذا الحقل'}) {
    if (value == null || value.trim().isEmpty) return 'أدخل $field';
    return null;
  }

  /// حدّ أدنى لطول النص.
  static String? minLength(
    String? value,
    int min, {
    String field = 'هذا الحقل',
  }) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return 'أدخل $field';
    if (v.length < min) return '$field لا يقل عن $min أحرف';
    return null;
  }

  /// اسم مستخدم صالح (3 أحرف على الأقل، بلا مسافات).
  static String? validUsername(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return 'أدخل اسم المستخدم';
    if (v.length < 3) return 'اسم المستخدم لا يقل عن 3 أحرف';
    if (v.contains(' ')) return 'اسم المستخدم لا يحتوي على مسافات';
    return null;
  }

  /// كلمة مرور صالحة (6 أحرف على الأقل).
  static String? validPassword(String? value) {
    final String v = value ?? '';
    if (v.isEmpty) return 'أدخل كلمة المرور';
    if (v.length < 6) return 'كلمة المرور لا تقل عن 6 أحرف';
    return null;
  }

  /// بريد إلكتروني اختياري.
  static String? validOptionalEmail(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return null;
    if (!_emailPattern.hasMatch(v)) return 'أدخل بريدًا إلكترونيًا صحيحًا';
    return null;
  }

  /// مبلغ مالي موجب.
  static String? validAmount(String? value) {
    final String v = (value ?? '').trim();
    if (v.isEmpty) return 'أدخل المبلغ';
    final num? parsed = num.tryParse(v);
    if (parsed == null) return 'أدخل رقمًا صحيحًا';
    if (parsed <= 0) return 'يجب أن يكون المبلغ أكبر من صفر';
    return null;
  }
}
