// core/widgets/loading_shimmer.dart
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'skeleton_box.dart';

/// هيكل تحميل موحّد للقوائم: ترويسة اختيارية ثم بطاقات وهمية بنبض ناعم.
///
/// يُستخدم أثناء جلب البيانات من الواجهة الخلفية بدلًا من مؤشّر دوّار صارخ،
/// ويحافظ على ارتداد التمرير حتى يعمل مع [RefreshIndicator].
class LoadingShimmer extends StatelessWidget {
  const LoadingShimmer({
    super.key,
    this.itemCount = 5,
    this.itemHeight = 96,
    this.spacing = AppSpacing.sm + 4,
    this.showHeader = true,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  /// عدد البطاقات الوهمية.
  final int itemCount;

  /// ارتفاع البطاقة الوهمية.
  final double itemHeight;

  /// المسافة بين البطاقات.
  final double spacing;

  /// إظهار هيكل الترويسة (عنوان + أيقونة).
  final bool showHeader;

  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: <Widget>[
        if (showHeader) ...<Widget>[
          const Row(
            children: <Widget>[
              Expanded(child: SkeletonBox(height: 30, width: 160)),
              SizedBox(width: AppSpacing.md),
              SkeletonBox(width: 42, height: 42, radius: AppSpacing.radiusSm),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        for (int i = 0; i < itemCount; i++) ...<Widget>[
          SkeletonBox(height: itemHeight),
          if (i != itemCount - 1) SizedBox(height: spacing),
        ],
      ],
    );
  }
}
