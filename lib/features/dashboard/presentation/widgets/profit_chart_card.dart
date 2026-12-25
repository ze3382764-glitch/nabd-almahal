import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/dashboard_models.dart';

/// بطاقة "أرباح آخر 7 أيام": مخطّط خطّي/مساحي مرسوم بالكامل عبر
/// [CustomPainter] (بلا أي حزمة خارجية)، مع تعبئة خضراء مائية ناعمة
/// وخطوط شبكة خفيفة وتسميات أيام الأسبوع.
class ProfitChartCard extends StatelessWidget {
  const ProfitChartCard({super.key, required this.points});

  final List<DailySalesPoint> points;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'أرباح آخر 7 أيام',
                  style: text.titleMedium?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.tealSoft,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  'هذا الأسبوع',
                  style: text.labelSmall?.copyWith(
                    color: AppColors.tealDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 172,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double t, Widget? child) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: _ProfitChartPainter(
                    points: points,
                    progress: t,
                    labelStyle: text.labelSmall!.copyWith(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfitChartPainter extends CustomPainter {
  const _ProfitChartPainter({
    required this.points,
    required this.progress,
    required this.labelStyle,
  });

  final List<DailySalesPoint> points;
  final double progress;
  final TextStyle labelStyle;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const double padH = 16;
    const double padTop = 16;
    const double labelReserve = 24;
    final double left = padH;
    final double right = size.width - padH;
    final double top = padTop;
    final double bottom = size.height - labelReserve;
    final double chartW = right - left;
    final double chartH = bottom - top;
    if (chartW <= 0 || chartH <= 0) return;

    final int n = points.length;
    double minV = points.first.amount;
    double maxV = points.first.amount;
    for (final DailySalesPoint p in points) {
      minV = math.min(minV, p.amount);
      maxV = math.max(maxV, p.amount);
    }
    final double span = (maxV - minV) == 0 ? 1 : (maxV - minV);

    // خطوط الشبكة الأفقية.
    final Paint gridPaint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final double y = top + chartH * (i / 3);
      canvas.drawLine(Offset(left, y), Offset(right, y), gridPaint);
    }

    double xAt(int i) => n == 1 ? left + chartW / 2 : left + chartW * i / (n - 1);
    double yAt(double v) => bottom - 8 - ((v - minV) / span) * (chartH - 16);

    final List<Offset> pts = List<Offset>.generate(
      n,
      (int i) => Offset(xAt(i), yAt(points[i].amount)),
    );

    final double reveal = progress.clamp(0.0, 1.0);

    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(left, top - 6, left + chartW * reveal + 8, bottom + 6),
    );

    // المنطقة المعبّأة تحت الخط.
    final Path area = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < n; i++) {
      area.lineTo(pts[i].dx, pts[i].dy);
    }
    area
      ..lineTo(pts.last.dx, bottom)
      ..lineTo(pts.first.dx, bottom)
      ..close();

    final Paint areaPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          Color(0x3800A896), // teal ~22%
          Color(0x0000A896), // teal شفاف
        ],
      ).createShader(Rect.fromLTRB(left, top, right, bottom));
    canvas.drawPath(area, areaPaint);

    // الخط نفسه.
    final Path line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 1; i < n; i++) {
      line.lineTo(pts[i].dx, pts[i].dy);
    }
    final Paint linePaint = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(line, linePaint);

    // النقاط: حلقة بيضاء لكل نقطة، ونقطة ممتلئة للأحدث.
    final Paint dotFill = Paint()..color = AppColors.surface;
    final Paint dotRing = Paint()
      ..color = AppColors.teal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final Offset p in pts) {
      canvas.drawCircle(p, 3.2, dotFill);
      canvas.drawCircle(p, 3.2, dotRing);
    }
    canvas.drawCircle(pts.last, 4.4, Paint()..color = AppColors.teal);
    canvas.drawCircle(
      pts.last,
      4.4,
      Paint()
        ..color = AppColors.surface
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    canvas.restore();

    // تسميات الأيام أسفل النقاط.
    for (int i = 0; i < n; i++) {
      final TextPainter tp = TextPainter(
        text: TextSpan(text: points[i].date, style: labelStyle),
        textDirection: TextDirection.rtl,
      )..layout();
      tp.paint(canvas, Offset(xAt(i) - tp.width / 2, bottom + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _ProfitChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.points != points ||
      oldDelegate.labelStyle != labelStyle;
}
