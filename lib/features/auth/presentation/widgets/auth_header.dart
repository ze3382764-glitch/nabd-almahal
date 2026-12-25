// features/auth/presentation/widgets/auth_header.dart
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_logo.dart';

class AuthHeader extends StatelessWidget {
  const AuthHeader({
    super.key,
    this.title = 'نبض المحل',
    this.tagline = 'إدارة ذكية لمحلك',
    this.logoSize = 56,
    this.showTagline = true,
  });

  final String title;
  final String tagline;
  final double logoSize;
  final bool showTagline;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        BrandLogoMark(size: logoSize),
        const SizedBox(height: AppSpacing.lg),
        Text(
          title,
          style: text.headlineLarge?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        if (showTagline) ...<Widget>[
          const SizedBox(height: AppSpacing.xs + 2),
          Text(
            tagline,
            style: text.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ],
    );
  }
}
