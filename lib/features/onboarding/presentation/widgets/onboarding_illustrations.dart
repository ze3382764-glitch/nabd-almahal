// features/onboarding/presentation/widgets/onboarding_illustrations.dart
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';

/// رسم توضيحي متجهي مخصّص لكل صفحة من صفحات الترحيب — مرسوم بالكامل
/// عبر [CustomPaint] بلا أي صور شبكية، وبنفس هوية العلامة.
class OnboardingIllustration extends StatelessWidget {
  const OnboardingIllustration({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) {
    final CustomPainter painter = switch (index) {
      0 => const _SalesPainter(),
      1 => const _StockPainter(),
      _ => const _ForecastPainter(),
    };

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.border),
      ),
      child: AspectRatio(
        aspectRatio: 1,
        child: CustomPaint(painter: painter),
      ),
    );
  }
}

// ===========================================================================
// أدوات رسم مشتركة
// ===========================================================================

Paint _fill(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.fill;

Paint _stroke(Color color, double width) => Paint()
  ..color = color
  ..strokeWidth = width
  ..style = PaintingStyle.stroke
  ..strokeCap = StrokeCap.round
  ..strokeJoin = StrokeJoin.round;

RRect _rr(Rect rect, double radius) =>
    RRect.fromRectAndRadius(rect, Radius.circular(radius));

void _dashed(Canvas canvas, Offset a, Offset b, Paint paint, double dash,
    double gap) {
  final Path path = Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy);
  for (final PathMetric metric in path.computeMetrics()) {
    double distance = 0;
    while (distance < metric.length) {
      final double next = math.min(distance + dash, metric.length);
      canvas.drawPath(metric.extractPath(distance, next), paint);
      distance = next + gap;
    }
  }
}

Path _polyline(List<Offset> points) {
  final Path path = Path()..moveTo(points.first.dx, points.first.dy);
  for (int i = 1; i < points.length; i++) {
    path.lineTo(points[i].dx, points[i].dy);
  }
  return path;
}

// ===========================================================================
// الصفحة 1 — إدارة المبيعات (فاتورة + نبض)
// ===========================================================================

class _SalesPainter extends CustomPainter {
  const _SalesPainter();

  @override

  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // بطاقة الفاتورة.
    final Rect card = Rect.fromLTWH(w * 0.22, h * 0.14, w * 0.56, h * 0.62);
    final RRect cardR = _rr(card, w * 0.05);
    canvas.drawRRect(
      cardR.shift(Offset(0, h * 0.02)),
      _fill(const Color(0x120B2545)),
    );
    canvas.drawRRect(cardR, _fill(Colors.white));
    canvas.drawRRect(cardR, _stroke(AppColors.border, 1.2));

    // صفّ عنوان الفاتورة (شريحة مائية).
    final Rect chip = Rect.fromLTWH(
      card.left + w * 0.05,
      card.top + h * 0.05,
      w * 0.22,
      h * 0.04,
    );
    canvas.drawRRect(_rr(chip, 99), _fill(AppColors.tealSoft));
    canvas.drawRRect(
      _rr(
        Rect.fromLTWH(
          chip.right + w * 0.02,
          chip.top,
          w * 0.10,
          h * 0.04,
        ),
        99,
      ),
      _fill(AppColors.border),
    );

    // أسطر عناصر الفاتورة.
    final List<double> widths = <double>[0.42, 0.30, 0.48, 0.26];
    double lineY = card.top + h * 0.15;
    for (final double ratio in widths) {
      canvas.drawRRect(
        _rr(
          Rect.fromLTWH(card.left + w * 0.05, lineY, w * ratio, h * 0.022),
          99,
        ),
        _fill(AppColors.border),
      );
      lineY += h * 0.065;
    }

    // فاصل.
    canvas.drawLine(
      Offset(card.left + w * 0.05, card.bottom - h * 0.13),
      Offset(card.right - w * 0.05, card.bottom - h * 0.13),
      _stroke(AppColors.border, 1.2),
    );

    // صفّ الإجمالي (شريط كحلي + مقطع مائي).
    final Rect total = Rect.fromLTWH(
      card.left + w * 0.05,
      card.bottom - h * 0.105,
      w * 0.44,
      h * 0.05,
    );
    canvas.drawRRect(_rr(total, 99), _fill(AppColors.navy));
    canvas.drawRRect(
      _rr(
        Rect.fromLTWH(total.right - w * 0.13, total.top, w * 0.13, total.height),
        99,
      ),
      _fill(AppColors.teal),
    );

    // خطّ النبض أسفل البطاقة.
    final double baseY = h * 0.86;
    final List<Offset> pulse = <Offset>[
      Offset(w * 0.12, baseY),
      Offset(w * 0.33, baseY),
      Offset(w * 0.42, baseY - h * 0.10),
      Offset(w * 0.52, baseY + h * 0.08),
      Offset(w * 0.60, baseY),
      Offset(w * 0.88, baseY),
    ];
    canvas.drawPath(_polyline(pulse), _stroke(AppColors.teal, w * 0.022));
    canvas.drawCircle(
      Offset(w * 0.88, baseY),
      w * 0.018,
      _fill(AppColors.teal),
    );

    // شارة صاعدة (نمو).
    final Rect badge = Rect.fromLTWH(w * 0.06, h * 0.34, w * 0.17, w * 0.17);
    canvas.drawRRect(
      _rr(badge.shift(Offset(0, h * 0.01)), w * 0.045),
      _fill(const Color(0x120B2545)),
    );
    canvas.drawRRect(_rr(badge, w * 0.045), _fill(Colors.white));
    canvas.drawRRect(_rr(badge, w * 0.045), _stroke(AppColors.border, 1.2));

    final List<Offset> arrow = <Offset>[
      Offset(badge.left + w * 0.04, badge.bottom - h * 0.035),
      Offset(badge.left + w * 0.075, badge.center.dy),
      Offset(badge.center.dx, badge.center.dy - h * 0.01),
      Offset(badge.right - w * 0.04, badge.top + h * 0.035),
    ];
    canvas.drawPath(_polyline(arrow), _stroke(AppColors.teal, w * 0.014));
    canvas.drawCircle(
      arrow.last,
      w * 0.012,
      _fill(AppColors.teal),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===========================================================================
// الصفحة 2 — متابعة المخزون (رفوف + تنبيه)
// ===========================================================================

class _StockPainter extends CustomPainter {
  const _StockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // شبكة صناديق 2×3 تمثّل الرفوف.
    final double boxW = w * 0.20;
    final double boxH = h * 0.185;
    final double gapX = w * 0.045;
    final double gapY = h * 0.075;
    final double startX = w * 0.13;
    final double startY = h * 0.22;

    // حالة كل صندوق: 0 ممتلئ، 1 منخفض، 2 فارغ.
    const List<int> states = <int>[0, 0, 0, 0, 1, 2];

    for (int row = 0; row < 2; row++) {
      for (int col = 0; col < 3; col++) {
        final int index = row * 3 + col;
        final int state = states[index];
        final Rect box = Rect.fromLTWH(
          startX + col * (boxW + gapX),
          startY + row * (boxH + gapY),
          boxW,
          boxH,
        );
        final RRect rrect = _rr(box, w * 0.035);

        switch (state) {
          case 0:
            canvas.drawRRect(rrect, _fill(AppColors.navy));
            // شريط علوي مائي داخل الصندوق.
            canvas.drawRRect(
              _rr(
                Rect.fromLTWH(
                  box.left + boxW * 0.18,
                  box.top + boxH * 0.20,
                  boxW * 0.64,
                  boxH * 0.12,
                ),
                99,
              ),
              _fill(AppColors.teal),
            );
            canvas.drawRRect(
              _rr(
                Rect.fromLTWH(
                  box.left + boxW * 0.18,
                  box.top + boxH * 0.48,
                  boxW * 0.40,
                  boxH * 0.10,
                ),
                99,
              ),
              _fill(Colors.white.withValues(alpha: 0.55)),
            );
          case 1:
            canvas.drawRRect(rrect, _fill(AppColors.warning));
            // مؤشّر منخفض (نمط أسهم لأسفل).
            for (int i = 0; i < 3; i++) {
              canvas.drawRRect(
                _rr(
                  Rect.fromLTWH(
                    box.left + boxW * 0.22 + i * boxW * 0.20,
                    box.top + boxH * 0.35 + i * boxH * 0.10,
                    boxW * 0.12,
                    boxH * 0.10,
                  ),
                  99,
                ),
                _fill(Colors.white.withValues(alpha: 0.85)),
              );
            }
          case 2:
            canvas.drawRRect(rrect, _fill(Colors.white));
            _dashed(
              canvas,
              box.topCenter,
              box.bottomCenter,
              _stroke(AppColors.borderStrong, 1.4),
              5,
              5,
            );
            canvas.drawRRect(rrect, _stroke(AppColors.borderStrong, 1.4));
        }
      }
    }

    // شارة التنبيه أعلى اليمين.
    final Offset bellCenter = Offset(w * 0.80, h * 0.20);
    final double bellR = w * 0.085;
    canvas.drawCircle(
      bellCenter,
      bellR + 3,
      _fill(Colors.white),
    );
    canvas.drawCircle(bellCenter, bellR, _fill(AppColors.error));
    // علامة التعجّب.
    canvas.drawRRect(
      _rr(
        Rect.fromLTWH(
          bellCenter.dx - w * 0.012,
          bellCenter.dy - bellR * 0.5,
          w * 0.024,
          bellR * 0.75,
        ),
        99,
      ),
      _fill(Colors.white),
    );
    canvas.drawCircle(
      Offset(bellCenter.dx, bellCenter.dy + bellR * 0.42),
      w * 0.014,
      _fill(Colors.white),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ===========================================================================
// الصفحة 3 — التوقّع الذكي (مخطّط زمني + نطاق ثقة)
// ===========================================================================

class _ForecastPainter extends CustomPainter {
  const _ForecastPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // منطقة الرسم.
    final Rect plot = Rect.fromLTWH(w * 0.12, h * 0.16, w * 0.78, h * 0.62);

    // خطوط شبكية أفقية.
    for (int i = 0; i <= 3; i++) {
      final double y = plot.top + plot.height * (i / 3);
      canvas.drawLine(
        Offset(plot.left, y),
        Offset(plot.right, y),
        _stroke(AppColors.border, 1),
      );
    }
    // محورا الإحداثيات.
    canvas.drawPath(
      _polyline(<Offset>[
        Offset(plot.left, plot.top - h * 0.02),
        Offset(plot.left, plot.bottom + h * 0.04),
        Offset(plot.right + w * 0.02, plot.bottom + h * 0.04),
      ]),
      _stroke(AppColors.borderStrong, 1.4),
    );

    // نقاط المبيعات الفعلية (القسم التاريخي).
    final List<double> historyFrac = <double>[0.62, 0.48, 0.55, 0.36];
    final int historyCount = historyFrac.length;
    final double stepX = plot.width / 6;
    final List<Offset> history = <Offset>[
      for (int i = 0; i < historyCount; i++)
        Offset(plot.left + stepX * i, plot.bottom - plot.height * historyFrac[i]),
    ];
    canvas.drawPath(_polyline(history), _stroke(AppColors.navy, w * 0.02));

    // فاصل "اليوم".
    final double todayX = history.last.dx;
    _dashed(
      canvas,
      Offset(todayX, plot.top - h * 0.02),
      Offset(todayX, plot.bottom + h * 0.04),
      _stroke(AppColors.textMuted, 1.4),
      5,
      5,
    );

    // نقاط التوقّع.
    final List<double> forecastFrac = <double>[0.30, 0.20, 0.10];
    final List<Offset> forecast = <Offset>[
      for (int i = 0; i < forecastFrac.length; i++)
        Offset(
          todayX + stepX * (i + 1),
          plot.bottom - plot.height * forecastFrac[i],
        ),
    ];

    // نطاق الثقة (مساحة مائية شفّافة).
    final Path band = Path()
      ..moveTo(todayX, plot.bottom - plot.height * historyFrac.last)
      ..lineTo(forecast.first.dx, forecast.first.dy - h * 0.045)
      ..lineTo(forecast.last.dx, forecast.last.dy - h * 0.05)
      ..lineTo(forecast.last.dx, forecast.last.dy + h * 0.06)
      ..lineTo(forecast.first.dx, forecast.first.dy + h * 0.05)
      ..close();
    canvas.drawPath(band, _fill(AppColors.teal.withValues(alpha: 0.12)));

    // خطّ التوقّع المتقطّع.
    final List<Offset> forecastLine = <Offset>[
      Offset(todayX, plot.bottom - plot.height * historyFrac.last),
      ...forecast,
    ];
    for (int i = 0; i < forecastLine.length - 1; i++) {
      _dashed(
        canvas,
        forecastLine[i],
        forecastLine[i + 1],
        _stroke(AppColors.teal, w * 0.02),
        7,
        6,
      );
    }

    // نقاط البيانات.
    for (final Offset p in history) {
      canvas.drawCircle(p, w * 0.015, _fill(Colors.white));
      canvas.drawCircle(p, w * 0.015, _stroke(AppColors.navy, w * 0.012));
    }
    for (final Offset p in forecast) {
      canvas.drawCircle(p, w * 0.014, _fill(AppColors.teal));
      canvas.drawCircle(p, w * 0.014, _stroke(Colors.white, w * 0.01));
    }

    // شارة "توقّع".
    final Rect tag = Rect.fromLTWH(
      plot.right - w * 0.20,
      plot.top - h * 0.015,
      w * 0.22,
      h * 0.05,
    );
    canvas.drawRRect(_rr(tag, 99), _fill(AppColors.teal));
    canvas.drawRRect(
      _rr(
        Rect.fromLTWH(
          tag.left + w * 0.045,
          tag.center.dy - h * 0.006,
          w * 0.13,
          h * 0.012,
        ),
        99,
      ),
      _fill(Colors.white.withValues(alpha: 0.9)),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
