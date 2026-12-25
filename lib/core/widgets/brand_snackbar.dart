import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../theme/app_theme.dart';

/// أنواع رسائل التنبيه السفلية.
enum BrandSnackType { success, error, info, warning }

/// يُظهر تنبيهًا سفليًا بهوية العلامة (لا الأحمر الافتراضي):
/// خلفية دلالية، أيقونة، ونص أبيض، بحواف دائرية ومسافة داخلية أنيقة.
void showBrandSnackBar(
  BuildContext context,
  String message, {
  BrandSnackType type = BrandSnackType.info,
}) {
  late final Color background;
  late final IconData icon;

  switch (type) {
    case BrandSnackType.success:
      background = AppColors.success;
      icon = Icons.check_circle_rounded;
      break;
    case BrandSnackType.error:
      background = AppColors.error;
      icon = Icons.error_rounded;
      break;
    case BrandSnackType.info:
      background = AppColors.navy;
      icon = Icons.info_rounded;
      break;
    case BrandSnackType.warning:
      background = AppColors.warning;
      icon = Icons.warning_amber_rounded;
      break;
  }

  final TextTheme text = Theme.of(context).textTheme;

  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: background,
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(AppSpacing.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radius),
        ),
        content: Row(
          children: <Widget>[
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Text(
                message,
                style: text.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
}
