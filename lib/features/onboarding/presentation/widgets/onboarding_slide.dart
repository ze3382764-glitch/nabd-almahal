import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import 'onboarding_illustrations.dart';

/// محتوى صفحة واحدة من صفحات الترحيب، مع دعم تأثير اختلاف المنظر (Parallax)
/// عبر تحريك الرسم أفقيًا وتبديل الشفافية حسب بُعد الصفحة عن المركز.
class OnboardingSlide extends StatelessWidget {
  const OnboardingSlide({
    super.key,
    required this.index,
    required this.title,
    required this.body,
    this.parallax = 0,
    this.opacity = 1,
  });

  final int index;
  final String title;
  final String body;

  /// إزاحة الصفحة الحالية عن المركز (-1..1).
  final double parallax;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Flexible(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Transform.translate(
              offset: Offset(-parallax * 48, 0),
              child: Opacity(
                opacity: opacity.clamp(0.0, 1.0),
                child: OnboardingIllustration(index: index),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Column(
              children: <Widget>[
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm + 2),
                Text(
                  body,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
