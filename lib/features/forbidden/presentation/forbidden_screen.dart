// features/forbidden/presentation/forbidden_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_button.dart';

/// شاشة "غير مصرّح": تظهر عند محاولة الوصول إلى مسار لا يملك المستخدم
/// صلاحيته (وفق مصفوفة الأدوار RBAC).
class ForbiddenScreen extends StatelessWidget {
  const ForbiddenScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.10),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 38,
                    color: AppColors.error,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  'غير مصرّح لك بالوصول إلى هذه الصفحة',
                  textAlign: TextAlign.center,
                  style: text.titleMedium?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs + 2),
                Text(
                  'تواصل مع صاحب المحل للحصول على الصلاحية المناسبة.',
                  textAlign: TextAlign.center,
                  style: text.bodySmall,
                ),
                const SizedBox(height: AppSpacing.xl),
                BrandButton(
                  label: 'العودة للرئيسية',
                  icon: Icons.home_rounded,
                  onPressed: () => AppRoutes.goHome(context),
                  expand: false,
                  variant: BrandButtonVariant.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
