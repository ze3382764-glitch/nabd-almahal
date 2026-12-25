// core/theme/app_theme.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/app_colors.dart';


class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
  static const double huge = 64;

  static const double radiusSm = 10;
  static const double radius = 14;
  static const double radiusLg = 20;

  /// الارتفاع القياسي لعناصر الإدخال والأزرار الأساسية.
  static const double controlHeight = 56;

  static const EdgeInsets screenH = EdgeInsets.symmetric(horizontal: lg);
}

/// بناء ثيم التطبيق (Material 3 مُخصّص بالكامل — بلا مظهر Material الافتراضي).
class AppTheme {
  const AppTheme._();

  /// الخط الرسمي "Cairo" بأوزانه المطلوبة.
  static TextTheme _textTheme() {
    TextStyle cairo(
      double size,
      FontWeight weight, {
      double? height,
      double? letterSpacing,
      Color color = AppColors.textPrimary,
    }) {
      return GoogleFonts.cairo(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color,
      );
    }

    return TextTheme(
      // عناوين ضخمة — ثقيلة وتتبّع ضيّق.
      displayLarge: cairo(48, FontWeight.w800, height: 1.15, letterSpacing: -1.2),
      displayMedium: cairo(40, FontWeight.w800, height: 1.18, letterSpacing: -1.0),
      displaySmall: cairo(32, FontWeight.w800, height: 1.2, letterSpacing: -0.8),
      // عناوين الأقسام.
      headlineLarge: cairo(28, FontWeight.w800, height: 1.25, letterSpacing: -0.6),
      headlineMedium: cairo(24, FontWeight.w700, height: 1.3, letterSpacing: -0.4),
      headlineSmall: cairo(20, FontWeight.w700, height: 1.35, letterSpacing: -0.2),
      // عناوين فرعية.
      titleLarge: cairo(18, FontWeight.w700, height: 1.4),
      titleMedium: cairo(16, FontWeight.w600, height: 1.4),
      titleSmall: cairo(14, FontWeight.w600, height: 1.4),
      // نصوص المتن.
      bodyLarge: cairo(16, FontWeight.w400, height: 1.7, color: AppColors.textSecondary),
      bodyMedium: cairo(14, FontWeight.w400, height: 1.7, color: AppColors.textSecondary),
      bodySmall: cairo(13, FontWeight.w400, height: 1.6, color: AppColors.textMuted),
      // التسميات.
      labelLarge: cairo(15, FontWeight.w700, height: 1.2),
      labelMedium: cairo(13, FontWeight.w600, height: 1.2, color: AppColors.textSecondary),
      labelSmall: cairo(12, FontWeight.w600, height: 1.2, color: AppColors.textMuted),
    );
  }

  static ThemeData light() {
    final TextTheme text = _textTheme();

    const ColorScheme scheme = ColorScheme.light(
      primary: AppColors.navy,
      onPrimary: Colors.white,
      primaryContainer: AppColors.navySoft,
      onPrimaryContainer: Colors.white,
      secondary: AppColors.teal,
      onSecondary: Colors.white,
      secondaryContainer: AppColors.tealSoft,
      onSecondaryContainer: AppColors.tealDark,
      tertiary: AppColors.info,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
      surfaceContainerLowest: AppColors.surface,
      surfaceContainerLow: AppColors.background,
      surfaceContainer: AppColors.surfaceMuted,
      onSurfaceVariant: AppColors.textSecondary,
      outline: AppColors.borderStrong,
      outlineVariant: AppColors.border,
      error: AppColors.error,
      onError: Colors.white,
      shadow: Color(0x0F0B2545),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.background,
      textTheme: text,
      primaryTextTheme: text.apply(
        bodyColor: AppColors.textOnDark,
        displayColor: AppColors.textOnDark,
      ),
      // شريط علوي مسطّح بلا ظل افتراضي.
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleLarge,
        iconTheme: const IconThemeData(color: AppColors.navy),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      // أزرار مرتفعة افتراضية = أخضر مائي بنص أبيض عريض.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.teal,
          foregroundColor: Colors.white,
          disabledBackgroundColor: AppColors.teal.withValues(alpha: 0.4),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size.fromHeight(AppSpacing.controlHeight),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          minimumSize: const Size.fromHeight(AppSpacing.controlHeight),
          side: const BorderSide(color: AppColors.borderStrong, width: 1.2),
          textStyle: text.labelLarge,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.tealDark,
          textStyle: text.labelMedium,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.md,
        ),
        hintStyle: text.bodyMedium?.copyWith(color: AppColors.textMuted),
        border: _inputBorder(AppColors.border),
        enabledBorder: _inputBorder(AppColors.border),
        focusedBorder: _inputBorder(AppColors.teal, width: 1.6),
        errorBorder: _inputBorder(AppColors.error),
        focusedErrorBorder: _inputBorder(AppColors.error, width: 1.6),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        side: const BorderSide(color: AppColors.borderStrong, width: 1.4),
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.teal;
          return Colors.transparent;
        }),
        checkColor: const WidgetStatePropertyAll(Colors.white),
      ),
      dropdownMenuTheme: const DropdownMenuThemeData(),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.navy,
        contentTextStyle: text.bodyMedium?.copyWith(color: AppColors.textOnDark),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.teal,
        linearTrackColor: AppColors.tealSoft,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: <TargetPlatform, PageTransitionsBuilder>{
          TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
        },
      ),
    );
  }

  static OutlineInputBorder _inputBorder(Color color, {double width = 1}) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radius),
      borderSide: BorderSide(color: color, width: width),
    );
  }
}
