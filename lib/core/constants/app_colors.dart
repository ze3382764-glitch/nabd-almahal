// core/constants/app_colors.dart
import 'package:flutter/material.dart';


class AppColors {
  const AppColors._();

  // ---------------------------------------------------------------------------
  // الهوية الأساسية
  // ---------------------------------------------------------------------------
  static const Color navy = Color(0xFF0B2545); // الرئيسي — ثقة واستقرار
  static const Color navyDeep = Color(0xFF071A33); // تدرّج أغمق للخلفيات الداكنة
  static const Color navySoft = Color(0xFF1E3E63); // كحلي فاتح للتدرّجات الناعمة

  static const Color teal = Color(0xFF00A896); // مميّز — نمو وربح ونبض
  static const Color tealDark = Color(0xFF00897B); // حالة الضغط للأزرار
  static const Color tealSoft = Color(0xFFE1F6F3); // خلفية ناعمة للشرائح والرموز

  // ---------------------------------------------------------------------------
  // الأسطح والخلفيات
  // ---------------------------------------------------------------------------
  static const Color background = Color(0xFFF7F9FC); // خلفية التطبيق الدافئة
  static const Color surface = Color(0xFFFFFFFF); // البطاقات البيضاء
  static const Color surfaceMuted = Color(0xFFF1F5FA); // أسطح ثانوية (حقول، شرائح)

  // ---------------------------------------------------------------------------
  // الحدود والفواصل
  // ---------------------------------------------------------------------------
  static const Color border = Color(0xFFE6EDF5); // حدود 1px للحقول
  static const Color borderStrong = Color(0xFFD3DEEB); // حدود عند التركيز/التمرير

  // ---------------------------------------------------------------------------
  // النصوص
  // ---------------------------------------------------------------------------
  static const Color textPrimary = Color(0xFF0B2545); // عناوين ونصوص أساسية
  static const Color textSecondary = Color(0xFF5A6B82); // نصوص ثانوية
  static const Color textMuted = Color(0xFF93A2B5); // تلميحات وأماكن الإدخال
  static const Color textOnDark = Color(0xFFF7F9FC); // نص فوق الأسطح الداكنة

  // ---------------------------------------------------------------------------
  // الحالات الدلالية
  // ---------------------------------------------------------------------------
  static const Color success = Color(0xFF1B9C85);
  static const Color warning = Color(0xFFF4A261);
  static const Color error = Color(0xFFD64545);
  static const Color info = Color(0xFF2D7FF9);

  // ---------------------------------------------------------------------------
  // الظلال
  // ---------------------------------------------------------------------------
  /// ظل البطاقات: blur=24، شفافية 0.06، إزاحة رأسية 8.
  static const List<BoxShadow> cardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x0F0B2545), // ~6% من الكحلي
      blurRadius: 24,
      offset: Offset(0, 8),
      spreadRadius: -4,
    ),
  ];

  /// ظل خفيف للأزرار والعناصر التفاعلية.
  static const List<BoxShadow> softShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x140B2545), // ~8%
      blurRadius: 16,
      offset: Offset(0, 6),
      spreadRadius: -6,
    ),
  ];
}
