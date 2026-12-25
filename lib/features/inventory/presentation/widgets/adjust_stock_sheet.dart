// features/inventory/presentation/widgets/adjust_stock_sheet.dart
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/brand_button.dart';
import '../../../../core/widgets/brand_snackbar.dart';
import '../../../../core/widgets/brand_text_field.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/inventory_repository.dart';

/// أنواع حركة ضبط المخزون.
enum _StockMoveType { inStock, outStock, adjust }

extension on _StockMoveType {
  String get apiValue {
    switch (this) {
      case _StockMoveType.inStock:
        return 'IN';
      case _StockMoveType.outStock:
        return 'OUT';
      case _StockMoveType.adjust:
        return 'ADJUST';
    }
  }

  String get label {
    switch (this) {
      case _StockMoveType.inStock:
        return 'إدخال';
      case _StockMoveType.outStock:
        return 'إخراج';
      case _StockMoveType.adjust:
        return 'جرد';
    }
  }

  String get hint {
    switch (this) {
      case _StockMoveType.inStock:
        return 'الكمية المضافة إلى المخزون';
      case _StockMoveType.outStock:
        return 'الكمية المسحوبة من المخزون';
      case _StockMoveType.adjust:
        return 'الكمية الفعلية بعد الجرد';
    }
  }
}

/// نافذة سفلية لتعديل كمية المخزون (إدخال/إخراج/جرد).
///
/// تُعيد [StockAdjustResult] عند النجاح عبر `Navigator.pop`، أو `null` عند الإلغاء.
class AdjustStockSheet extends StatefulWidget {
  const AdjustStockSheet({super.key, required this.product});

  final Product product;

  /// يعرض النافذة السفلية ويُعيد نتيجة التعديل.
  static Future<StockAdjustResult?> show(
    BuildContext context, {
    required Product product,
  }) {
    return showModalBottomSheet<StockAdjustResult>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (BuildContext sheetContext) =>
          AdjustStockSheet(product: product),
    );
  }

  @override
  State<AdjustStockSheet> createState() => _AdjustStockSheetState();
}

class _AdjustStockSheetState extends State<AdjustStockSheet> {
  final InventoryRepository _repository = InventoryApiRepository();
  final TextEditingController _quantityController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  _StockMoveType _type = _StockMoveType.inStock;
  String? _quantityError;
  bool _saving = false;

  @override
  void dispose() {
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;

    final String raw = _quantityController.text.trim();
    final num? parsed = num.tryParse(raw);
    String? error;
    if (raw.isEmpty) {
      error = 'أدخل الكمية';
    } else if (parsed == null) {
      error = 'أدخل رقمًا صحيحًا';
    } else if (parsed <= 0) {
      error = 'يجب أن تكون الكمية أكبر من صفر';
    }
    setState(() => _quantityError = error);
    if (error != null) return;

    setState(() => _saving = true);
    try {
      final StockAdjustResult result = await _repository.adjustStock(
        widget.product.id,
        movementType: _type.apiValue,
        quantity: parsed!.toDouble(),
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Product product = widget.product;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.lg,
          bottom: AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              'تعديل كمية المخزون',
              style: text.titleLarge?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 3),
            Text(product.name, style: text.bodySmall),
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(AppSpacing.radius),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: _StockStat(
                      label: 'الكمية الحالية',
                      value: '${product.currentStock} ${product.unit}',
                    ),
                  ),
                  Container(width: 1, height: 34, color: AppColors.border),
                  Expanded(
                    child: _StockStat(
                      label: 'الحد الأدنى',
                      value: '${product.minStock} ${product.unit}',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            _TypeSegment(
              value: _type,
              onChanged: (_StockMoveType value) => setState(() => _type = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            BrandTextField(
              label: 'الكمية',
              hint: _type.hint,
              controller: _quantityController,
              prefixIcon: Icons.numbers_rounded,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              errorText: _quantityError,
              required: true,
              onChanged: (_) {
                if (_quantityError != null) {
                  setState(() => _quantityError = null);
                }
              },
            ),
            const SizedBox(height: AppSpacing.md + 4),
            BrandTextField(
              label: 'ملاحظات (اختياري)',
              hint: 'سبب التعديل',
              controller: _notesController,
              prefixIcon: Icons.notes_rounded,
              maxLines: 2,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AppSpacing.xl),
            BrandButton(
              label: 'حفظ التعديل',
              icon: Icons.check_rounded,
              onPressed: _submit,
              isLoading: _saving,
            ),
          ],
        ),
      ),
    );
  }
}

class _StockStat extends StatelessWidget {
  const _StockStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      children: <Widget>[
        Text(label, style: text.labelSmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: text.titleMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// شريط مقسّم لاختيار نوع الحركة (إدخال/إخراج/جرد).
class _TypeSegment extends StatelessWidget {
  const _TypeSegment({required this.value, required this.onChanged});

  final _StockMoveType value;
  final ValueChanged<_StockMoveType> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          for (final _StockMoveType type in _StockMoveType.values)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(type),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: type == value ? AppColors.teal : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                    boxShadow: type == value ? AppColors.softShadow : null,
                  ),
                  child: Text(
                    type.label,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          color: type == value
                              ? Colors.white
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
