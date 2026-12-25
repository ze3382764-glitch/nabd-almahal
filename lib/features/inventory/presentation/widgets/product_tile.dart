import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import 'stock_status_badge.dart';

/// صف منتج في قائمة المخزون: أيقونة التصنيف داخل مربّع ملوّن،
/// الاسم والتصنيف والوحدة، الكمية الحالية، وشارة الحالة.
class ProductTile extends StatelessWidget {
  const ProductTile({super.key, required this.product, this.onTap});

  final Product product;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final StockStatus status =
        stockStatusOf(product.currentStock, product.minStock);
    final Color categoryColor = _categoryColor(product.category);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md - 2),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: categoryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
              ),
              child: Icon(
                _categoryIcon(product.category),
                size: 22,
                color: categoryColor,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${product.category.label} · ${product.unit}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatCurrency(product.sellingPrice),
                    style: text.bodySmall?.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  '${product.currentStock} ${product.unit}',
                  style: text.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                StockStatusBadge(status: status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Color _categoryColor(ProductCategory category) {
    switch (category) {
      case ProductCategory.food:
        return AppColors.teal;
      case ProductCategory.drinks:
        return AppColors.info;
      case ProductCategory.cleaning:
        return AppColors.warning;
      case ProductCategory.other:
        return AppColors.navySoft;
    }
  }

  static IconData _categoryIcon(ProductCategory category) {
    switch (category) {
      case ProductCategory.food:
        return Icons.rice_bowl_outlined;
      case ProductCategory.drinks:
        return Icons.local_drink_outlined;
      case ProductCategory.cleaning:
        return Icons.cleaning_services_outlined;
      case ProductCategory.other:
        return Icons.category_outlined;
    }
  }
}
