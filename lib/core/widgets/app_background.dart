import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// خلفية مؤسسية هادئة: لون دافئ فاتح، شبكة خفيفة جدًا (32px)،
/// وبقع ضوئية متدرّجة ناعمة أعلى يمين وأسفل يسار.
///
/// مصمّمة لتُوضع خلف نموذج الدخول/التسجيل مباشرة، فتمنح عمقًا بصريًا
/// دون أي صورة أو ضجيج بصري.
class AppBackground extends StatelessWidget {
  const AppBackground({
    super.key,
    required this.child,
    this.showGrid = true,
    this.glow = true,
  });

  final Widget child;
  final bool showGrid;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        const Positioned.fill(
          child: ColoredBox(color: AppColors.background),
        ),
        if (showGrid)
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _GridPainter()),
            ),
          ),
        if (glow) ...<Widget>[
          Positioned(
            top: -120,
            right: -90,
            child: _Glow(
              color: AppColors.teal,
              size: 320,
              opacity: 0.10,
            ),
          ),
          Positioned(
            bottom: -140,
            left: -110,
            child: _Glow(
              color: AppColors.navy,
              size: 360,
              opacity: 0.07,
            ),
          ),
        ],
        Positioned.fill(child: child),
      ],
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({
    required this.color,
    required this.size,
    required this.opacity,
  });

  final Color color;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: <Color>[
              color.withValues(alpha: opacity),
              color.withValues(alpha: 0),
            ],
            stops: const <double>[0.0, 1.0],
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter();

  static const double _cell = 32;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.55)
      ..strokeWidth = 1;

    for (double x = 0; x <= size.width; x += _cell) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += _cell) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
