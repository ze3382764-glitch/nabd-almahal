// core/widgets/brand_checkbox.dart
import 'package:flutter/material.dart';
import 'package:nabd_almahal/core/theme/app_theme.dart';

import '../constants/app_colors.dart';

/// صفّ اختيار (checkbox) بهوية العلامة مع نص مرن قابلاً للضغط.
///
/// مستخدم في "تذكرني" وفي الموافقة على الشروط والأحكام.
class BrandCheckbox extends StatelessWidget {
  const BrandCheckbox({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.hasError = false,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: value ? AppColors.teal : Colors.transparent,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: hasError
                      ? AppColors.error
                      : value
                          ? AppColors.teal
                          : AppColors.borderStrong,
                  width: 1.4,
                ),
              ),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 160),
                scale: value ? 1 : 0,
                child: const Icon(
                  Icons.check_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Text(
                  label,
                  style: text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
