import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// شعار "نبض المحل": مربّع كحلي بانحناء ناعم يحتوي خط نبض مائي متجاوب،
/// مرسوم بالكامل عبر [CustomPaint] (بلا صور شبكية).
class BrandLogoMark extends StatelessWidget {
  const BrandLogoMark({
    super.key,
    this.size = 52,
    this.withShadow = true,
    this.background = AppColors.navy,
    this.pulseColor = AppColors.teal,
  });

  final double size;
  final bool withShadow;
  final Color background;
  final Color pulseColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: withShadow ? AppColors.softShadow : null,
      ),
      child: CustomPaint(
        painter: _PulseMarkPainter(color: pulseColor),
      ),
    );
  }
}

class _PulseMarkPainter extends CustomPainter {
  const _PulseMarkPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double pad = w * 0.22;
    final double midY = h / 2;
    final double left = pad;
    final double right = w - pad;
    final double span = right - left;

    final Paint line = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..strokeWidth = w * 0.045
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    final Paint accent = Paint()
      ..color = color
      ..strokeWidth = w * 0.06
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    // الخطّ المستوي الخافت على الجانبين.
    canvas.drawLine(
      Offset(left, midY),
      Offset(left + span * 0.22, midY),
      line,
    );
    canvas.drawLine(
      Offset(left + span * 0.86, midY),
      Offset(right, midY),
      line,
    );

    // نبضة القلب في المنتصف — رمز اسم التطبيق.
    final Path pulse = Path()
      ..moveTo(left + span * 0.22, midY)
      ..lineTo(left + span * 0.36, midY)
      ..lineTo(left + span * 0.46, midY - h * 0.24)
      ..lineTo(left + span * 0.58, midY + h * 0.28)
      ..lineTo(left + span * 0.68, midY)
      ..lineTo(left + span * 0.86, midY);
    canvas.drawPath(pulse, accent);

    // نقطة النبض.
    canvas.drawCircle(
      Offset(left + span * 0.86, midY),
      w * 0.045,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _PulseMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}
