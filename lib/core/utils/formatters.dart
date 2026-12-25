// core/utils/formatters.dart

library;

const String _lydSuffix = 'د.ل';

/// يُنسّق رقمًا بفاصل الآلاف، مع عدد منازل عشرية اختياري.
String formatNumber(num value, {int decimals = 0}) {
  final bool negative = value < 0;
  final String fixed = value.abs().toStringAsFixed(decimals);
  final List<String> parts = fixed.split('.');
  final String intPart = parts.first;

  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < intPart.length; i++) {
    if (i > 0 && (intPart.length - i) % 3 == 0) buffer.write(',');
    buffer.write(intPart[i]);
  }

  String result = buffer.toString();
  if (parts.length > 1) result = '$result.${parts[1]}';
  return negative ? '-$result' : result;
}

/// يُنسّق مبلغًا بالدينار الليبي: `1,245 د.ل`.
String formatCurrency(num value, {int decimals = 0}) =>
    '${formatNumber(value, decimals: decimals)} $_lydSuffix';

/// يُنسّق نسبة مئوية بعلامة موجب/سالب صريحة: `+12.4%` أو `-3.2%`.
String formatPercent(double value, {int decimals = 1}) {
  final String sign = value > 0 ? '+' : (value < 0 ? '-' : '');
  return '$sign${value.abs().toStringAsFixed(decimals)}%';
}

/// يُنسّق مبلغًا ماليًا بالدينار الليبي: `1,245 د.ل` (مرادف لـ [formatCurrency]).
String formatMoney(num value, {int decimals = 0}) =>
    formatCurrency(value, decimals: decimals);

/// يُنسّق تاريخًا بصيغة يوم/شهر/سنة بالأرقام اللاتينية: `25/12/2026`.
String formatDate(DateTime date) {
  final String day = date.day.toString().padLeft(2, '0');
  final String month = date.month.toString().padLeft(2, '0');
  return '$day/$month/${date.year}';
}

/// يُنسّق وقتًا بنظام 12 ساعة: `10:24 ص`.
String formatTime(DateTime time) {
  final int hour24 = time.hour;
  final int hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final String period = hour24 < 12 ? 'ص' : 'م';
  final String minute = time.minute.toString().padLeft(2, '0');
  return '$hour12:$minute $period';
}

/// يُنسّق زمنًا نسبيًا لطيفًا: `منذ 5 دقائق`، `منذ ساعتين`، `منذ 3 أيام`.
String formatRelativeTime(DateTime time) {
  final Duration diff = DateTime.now().difference(time);
  if (diff.isNegative || diff.inMinutes < 1) return 'الآن';
  if (diff.inMinutes < 60) {
    return 'منذ ${_plural(diff.inMinutes, 'دقيقة', 'دقيقتان', 'دقائق')}';
  }
  if (diff.inHours < 24) {
    return 'منذ ${_plural(diff.inHours, 'ساعة', 'ساعتان', 'ساعات')}';
  }
  if (diff.inDays < 30) {
    return 'منذ ${_plural(diff.inDays, 'يوم', 'يومان', 'أيام')}';
  }
  return formatDate(time);
}

/// يُنسّق طابعًا زمنيًا لفاتورة على شكل «اليوم · 10:24 ص» أو «أمس · …» أو تاريخ.
String formatInvoiceDateTime(DateTime dateTime) {
  final DateTime now = DateTime.now();
  if (_isSameDay(dateTime, now)) return 'اليوم · ${formatTime(dateTime)}';
  final DateTime yesterday = now.subtract(const Duration(days: 1));
  if (_isSameDay(dateTime, yesterday)) return 'أمس · ${formatTime(dateTime)}';
  return '${formatDate(dateTime)} · ${formatTime(dateTime)}';
}

/// تاريخ بصيغة `YYYY-MM-DD` (لتمريره إلى واجهة الـ API).
String formatApiDate(DateTime date) {
  final String month = date.month.toString().padLeft(2, '0');
  final String day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _plural(int count, String one, String two, String many) {
  if (count == 1) return '$count $one';
  if (count == 2) return two;
  return '$count $many';
}
