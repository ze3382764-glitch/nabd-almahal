// features/sales/presentation/sale_form_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../inventory/data/models/product_model.dart';
import '../../inventory/data/repositories/inventory_repository.dart';
import '../data/models/sales_models.dart';
import '../data/repositories/sales_repository.dart';

/// سطر صنف داخل الفاتورة (منتج + كمية + سعر بيع قابل للتعديل).
class _SaleLine {
  _SaleLine({required this.product})
      : priceController = TextEditingController(text: _formatPrice(product.sellingPrice));

  final Product product;
  int quantity = 1;
  final TextEditingController priceController;

  double get unitPrice => double.tryParse(priceController.text.trim()) ?? 0;
  double get lineTotal => unitPrice * quantity;

  void dispose() => priceController.dispose();

  static String _formatPrice(double value) {
    return value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString();
  }
}

/// شاشة إنشاء فاتورة بيع جديدة.
class SaleFormScreen extends StatefulWidget {
  const SaleFormScreen({super.key});

  @override
  State<SaleFormScreen> createState() => _SaleFormScreenState();
}

class _SaleFormScreenState extends State<SaleFormScreen> {
  final SalesRepository _sales = SalesApiRepository();
  final InventoryRepository _inventory = InventoryApiRepository();

  final TextEditingController _customerController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _paidController = TextEditingController();

  final List<_SaleLine> _lines = <_SaleLine>[];

  Timer? _debounce;
  bool _searching = false;
  List<Product> _results = const <Product>[];
  PaymentMethod _method = PaymentMethod.cash;
  bool _submitting = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _customerController.dispose();
    _searchController.dispose();
    _discountController.dispose();
    _paidController.dispose();
    for (final _SaleLine line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  // ── الحسابات ───────────────────────────────────────────────────────────────
  double get _subTotal =>
      _lines.fold<double>(0, (double sum, _SaleLine line) => sum + line.lineTotal);

  double get _discount => double.tryParse(_discountController.text.trim()) ?? 0;

  double get _total => (_subTotal - _discount).clamp(0, double.infinity).toDouble();

  double get _paid => double.tryParse(_paidController.text.trim()) ?? 0;

  double get _change => _paid - _total;

  // ── البحث عن المنتجات ──────────────────────────────────────────────────────
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    final String term = value.trim();
    if (term.isEmpty) {
      setState(() {
        _results = const <Product>[];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _search(term));
  }

  Future<void> _search(String term) async {
    try {
      final List<Product> data = await _inventory.fetchProducts(search: term);
      if (!mounted || _searchController.text.trim() != term) return;
      setState(() {
        _results = data;
        _searching = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _searching = false);
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    }
  }

  void _addProduct(Product product) {
    final int index = _lines.indexWhere(
      (_SaleLine line) => line.product.id == product.id,
    );
    setState(() {
      if (index >= 0) {
        _lines[index].quantity += 1;
      } else {
        _lines.add(_SaleLine(product: product));
      }
      _results = const <Product>[];
      _searchController.clear();
    });
  }

  void _removeLine(int index) {
    setState(() {
      _lines[index].dispose();
      _lines.removeAt(index);
    });
  }

  void _changeQuantity(int index, int delta) {
    setState(() {
      final int next = _lines[index].quantity + delta;
      if (next <= 0) {
        _lines[index].dispose();
        _lines.removeAt(index);
      } else {
        _lines[index].quantity = next;
      }
    });
  }

  // ── الإرسال ────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_submitting) return;

    if (_lines.isEmpty) {
      showBrandSnackBar(
        context,
        'أضف صنفًا واحدًا على الأقل إلى الفاتورة',
        type: BrandSnackType.error,
      );
      return;
    }
    if (_discount < 0) {
      showBrandSnackBar(
        context,
        'الخصم لا يمكن أن يكون سالبًا',
        type: BrandSnackType.error,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final SaleResult result = await _sales.createSale(
        customerName: _customerController.text.trim().isEmpty
            ? 'عميل نقدي'
            : _customerController.text.trim(),
        paymentMethod: _method,
        discount: _discount,
        paidAmount: _paid,
        items: _lines
            .map(
              (_SaleLine line) => SaleItemInput(
                productId: line.product.numericId,
                quantity: line.quantity,
                unitPrice: line.unitPrice,
              ),
            )
            .toList(),
      );
      if (!mounted) return;

      await _showSuccess(result);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      // 422 وغيرها: رسالة عربية من الخادم.
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _showSuccess(SaleResult result) {
    final String invoice = result.invoiceNumber;
    final double total = result.total == 0 ? _total : result.total;
    final double change = result.change;
    final List<String> alerts = result.lowStockAlerts;

    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final TextTheme text = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: Row(
            children: <Widget>[
              const Icon(Icons.check_circle_rounded, color: AppColors.success),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'تم حفظ الفاتورة',
                style: text.titleMedium?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (invoice.isNotEmpty)
                _DialogRow(label: 'رقم الفاتورة', value: invoice),
              _DialogRow(label: 'الإجمالي', value: formatCurrency(total)),
              _DialogRow(
                label: change >= 0 ? 'الباقي' : 'المتبقّي على العميل',
                value: formatCurrency(change.abs()),
                highlight: change < 0,
              ),
              if (alerts.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.md),
                Row(
                  children: <Widget>[
                    const Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: AppColors.warning,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'تنبيه مخزون منخفض',
                      style: text.labelMedium?.copyWith(
                        color: AppColors.warning,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                for (final String name in alerts)
                  Text('• $name', style: text.bodySmall),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('تم'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.md,
            AppSpacing.sm,
            AppSpacing.md,
            AppSpacing.xl,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeader(),
              const SizedBox(height: AppSpacing.md),
              BrandTextField(
                compact: true,
                label: 'بحث',
                hint: 'ابحث عن منتج وأضفه للفاتورة',
                controller: _searchController,
                prefixIcon: Icons.search_rounded,
                onChanged: _onSearchChanged,
              ),
              if (_searching || _results.isNotEmpty) ...<Widget>[
                const SizedBox(height: AppSpacing.sm),
                _buildSearchResults(),
              ],
              const SizedBox(height: AppSpacing.lg),
              BrandTextField(
                label: 'اسم العميل (اختياري)',
                hint: 'اتركه فارغًا لعميل نقدي',
                controller: _customerController,
                prefixIcon: Icons.person_outline_rounded,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildLines(),
              const SizedBox(height: AppSpacing.lg),
              _buildPaymentChips(),
              const SizedBox(height: AppSpacing.lg),
              _buildTotals(),
              const SizedBox(height: AppSpacing.xl),
              BrandButton(
                label: 'حفظ الفاتورة',
                icon: Icons.check_rounded,
                onPressed: _submit,
                isLoading: _submitting,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_forward_rounded),
            color: AppColors.navy,
            tooltip: 'رجوع',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'فاتورة جديدة',
          style: text.headlineMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text('أضف الأصناف ثم أكّد البيع', style: text.bodySmall),
      ],
    );
  }

  Widget _buildSearchResults() {
    if (_searching) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.md),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: <Widget>[
          for (int i = 0; i < _results.length; i++) ...<Widget>[
            ListTile(
              onTap: () => _addProduct(_results[i]),
              leading: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.tealSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                ),
                child: const Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: AppColors.tealDark,
                ),
              ),
              title: Text(
                _results[i].name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              subtitle: Text(
                '${formatCurrency(_results[i].sellingPrice)} · متوفر ${_results[i].currentStock} ${_results[i].unit}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            if (i != _results.length - 1)
              const Divider(height: 1, color: AppColors.border),
          ],
        ],
      ),
    );
  }

  Widget _buildLines() {
    final TextTheme text = Theme.of(context).textTheme;

    if (_lines.isEmpty) {
      return const EmptyState(
        icon: Icons.shopping_cart_outlined,
        title: 'الفاتورة فارغة',
        message: 'ابحث عن منتج من الأعلى لإضافته إلى الفاتورة.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'الأصناف',
          style: text.titleSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (int i = 0; i < _lines.length; i++) ...<Widget>[
          _buildLineCard(i),
          if (i != _lines.length - 1) const SizedBox(height: AppSpacing.sm + 4),
        ],
      ],
    );
  }

  Widget _buildLineCard(int index) {
    final TextTheme text = Theme.of(context).textTheme;
    final _SaleLine line = _lines[index];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  line.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _removeLine(index),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(2),
                  child: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.error,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: <Widget>[
              _QuantityStepper(
                quantity: line.quantity,
                onDecrease: () => _changeQuantity(index, -1),
                onIncrease: () => _changeQuantity(index, 1),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _PriceField(
                  controller: line.priceController,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                formatCurrency(line.lineTotal),
                style: text.titleSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentChips() {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'طريقة الدفع',
          style: text.titleSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: <Widget>[
            for (final PaymentMethod method in PaymentMethod.values)
              GestureDetector(
                onTap: () => setState(() => _method = method),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: method == _method ? AppColors.teal : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                    border: Border.all(
                      color: method == _method ? AppColors.teal : AppColors.border,
                    ),
                    boxShadow: method == _method ? AppColors.softShadow : null,
                  ),
                  child: Text(
                    method.label,
                    style: text.labelMedium?.copyWith(
                      color: method == _method
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight:
                          method == _method ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildTotals() {
    final bool negativeChange = _change < 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        children: <Widget>[
          _TotalRow(label: 'المجموع الفرعي', value: formatCurrency(_subTotal)),
          const SizedBox(height: AppSpacing.md),
          BrandTextField(
            label: 'الخصم',
            hint: '0',
            controller: _discountController,
            prefixIcon: Icons.percent_rounded,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          BrandTextField(
            label: 'المبلغ المدفوع',
            hint: '0',
            controller: _paidController,
            prefixIcon: Icons.payments_outlined,
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.md),
          _TotalRow(
            label: 'الإجمالي',
            value: formatCurrency(_total),
            emphasize: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          _TotalRow(
            label: negativeChange ? 'المتبقّي على العميل' : 'الباقي',
            value: formatCurrency(_change.abs()),
            valueColor: negativeChange ? AppColors.warning : AppColors.success,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.emphasize = false,
    this.valueColor,
  });

  final String label;
  final String value;
  final bool emphasize;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Text(
          label,
          style: (emphasize ? text.titleSmall : text.bodySmall)?.copyWith(
            color: AppColors.navy,
            fontWeight: emphasize ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
        const Spacer(),
        Text(
          value,
          style: (emphasize ? text.titleMedium : text.titleSmall)?.copyWith(
            color: valueColor ?? AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.onDecrease,
    required this.onIncrease,
  });

  final int quantity;
  final VoidCallback onDecrease;
  final VoidCallback onIncrease;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          _StepperButton(
            icon: Icons.remove_rounded,
            onTap: onDecrease,
          ),
          SizedBox(
            width: 32,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            onTap: onIncrease,
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 38,
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: AppColors.navy),
      ),
    );
  }
}

class _PriceField extends StatelessWidget {
  const _PriceField({required this.controller, required this.onChanged});

  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textAlign: TextAlign.center,
      onChanged: onChanged,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w700,
          ),
      cursorColor: AppColors.teal,
      decoration: InputDecoration(
        isDense: true,
        labelText: 'سعر الوحدة',
        labelStyle: Theme.of(context).textTheme.labelSmall,
        filled: true,
        fillColor: AppColors.surfaceMuted,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          borderSide: const BorderSide(color: AppColors.teal, width: 1.6),
        ),
      ),
    );
  }
}

class _DialogRow extends StatelessWidget {
  const _DialogRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: <Widget>[
          Text(label, style: text.bodySmall),
          const Spacer(),
          Text(
            value,
            style: text.titleSmall?.copyWith(
              color: highlight ? AppColors.warning : AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
