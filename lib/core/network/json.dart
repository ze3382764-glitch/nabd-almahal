// core/network/json.dart
//
// مساعدات صغيرة لقراءة JSON الوارد من الواجهة الخلفية بأمان (بلا انهيار عند
// اختلاف أسماء المفاتيح أو غيابها).

Map<String, dynamic> asMap(dynamic value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  return const <String, dynamic>{};
}

List<dynamic> asList(dynamic value) {
  if (value is List) return value;
  return const <dynamic>[];
}

/// يقرأ قيمة رقمية صحيحة من مفتاح واحد أو أكثر.
int? asInt(dynamic value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value.toString());
}

/// يقرأ قيمة عشرية من مفتاح واحد أو أكثر.
double asDouble(dynamic value, {double fallback = 0}) {
  if (value == null) return fallback;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? fallback;
}

String asString(dynamic value, {String fallback = ''}) {
  if (value == null) return fallback;
  final String text = value.toString();
  return text.isEmpty ? fallback : text;
}

bool asBool(dynamic value, {bool fallback = false}) {
  if (value == null) return fallback;
  if (value is bool) return value;
  final String text = value.toString().toLowerCase();
  if (text == 'true' || text == '1') return true;
  if (text == 'false' || text == '0') return false;
  return fallback;
}

/// يعيد أول قيمة غير فارغة من قائمة مفاتيح محتملة (لتسامح أسماء الحقول).
dynamic pick(Map<String, dynamic> map, List<String> keys) {
  for (final String key in keys) {
    final dynamic value = map[key];
    if (value != null && value.toString().isNotEmpty) return value;
  }
  return null;
}
