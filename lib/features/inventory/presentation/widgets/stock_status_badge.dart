import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';

/// حالة توفّر المخزون لصنف.
enum StockStatus { available, low, out }

extension StockStatusX on StockStatus {
  String get label {
    switch (this) {
      case StockStatus.available:
        return 'متوفر';
      case StockStatus.low:
        return 'منخفض';
      case StockStatus.out:
        return 'نافذ';
    }
  }

  Color get color {
    switch (this) {
      case StockStatus.available:
        return AppColors.success;
      case StockStatus.low:
        return AppColors.warning;
      case StockStatus.out:
        return AppColors.error;
    }
  }
}

/// يشتقّ حالة المخزون من الكمية الحالية والحد الأدنى.
StockStatus stockStatusOf(int currentStock, int minStock) {
  if (currentStock <= 0) return StockStatus.out;
  if (currentStock <= minStock) return StockStatus.low;
  return StockStatus.available;
}

/// شارة حالة مخزون صغيرة ملوّنة.
class StockStatusBadge extends StatelessWidget {
  const StockStatusBadge({super.key, required this.status});

  final StockStatus status;

  @override
  Widget build(BuildContext context) {
    final Color color = status.color;
    // shade أغمق لألوان التحذير لضمان وضوح النص فوق الخلفية الفاتحة.
    final Color textColor = status == StockStatus.low
        ? Color.lerp(AppColors.warning, AppColors.navyDeep, 0.42)!
        : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        status.label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}
