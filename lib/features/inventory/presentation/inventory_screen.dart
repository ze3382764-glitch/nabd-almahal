// features/inventory/presentation/inventory_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../data/models/product_model.dart';
import '../data/repositories/inventory_repository.dart';
import 'movements_screen.dart';
import 'widgets/adjust_stock_sheet.dart';
import 'widgets/product_tile.dart';
import 'widgets/stock_status_badge.dart';

/// شاشة المخزون: البحث، تصفية الحالة والتصنيف، وقائمة المنتجات.
class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  static const List<String> _stockFilters = <String>['الكل', 'منخفض'];

  static const List<String> _categoryFilters = <String>[
    'مواد غذائية',
    'مشروبات',
    'منظفات',
    'أخرى',
  ];

  final InventoryRepository _repository = InventoryApiRepository();
  final TextEditingController _searchController = TextEditingController();

  Timer? _debounce;
  bool _isLoading = true;
  String? _error;
  int _stockFilter = 0;
  int _categoryFilter = -1; // -1 = بلا تصفية تصنيف (عرض الكل)
  List<Product> _products = const <Product>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final List<Product> data = await _repository.fetchProducts(
        search: _searchController.text,
        lowStock: _stockFilter == 1,
      );
      if (!mounted) return;
      setState(() {
        _products = data;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  /// يؤخّر البحث 300ms بعد آخر كتابة لتقليل الطلبات على الخادم.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _openProductForm({Product? product}) async {
    final Object? saved = await AppRoutes.goProductForm(context, product: product);
    if (saved == true) _load();
  }

  /// يفتح نافذة تعديل المخزون ثم يُحدّث القائمة ويعرض النتيجة.
  Future<void> _openAdjustStock(Product product) async {
    final StockAdjustResult? result =
        await AdjustStockSheet.show(context, product: product);
    if (result == null || !mounted) return;

    final String qty = result.newStock == result.newStock.roundToDouble()
        ? result.newStock.toStringAsFixed(0)
        : '${result.newStock}';
    showBrandSnackBar(
      context,
      'الكمية الجديدة: $qty ${product.unit}',
      type: BrandSnackType.success,
    );
    if (result.alertCreated) {
      // تنبيه إضافي بلون التحذير بعد ظهور رسالة النجاح.
      Future<void>.delayed(const Duration(milliseconds: 1800), () {
        if (mounted) {
          showBrandSnackBar(
            context,
            'تم إنشاء تنبيه نقص مخزون',
            type: BrandSnackType.warning,
          );
        }
      });
    }
    _load();
  }

  /// يفتح سجل حركات المخزون للمنتج.
  Future<void> _openMovements(Product product) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (BuildContext context) => MovementsScreen(product: product),
      ),
    );
  }

  /// يؤكّد إيقاف المنتج ثم ينفّذ الحذف المنطقي.
  Future<void> _confirmDeactivate(Product product) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: Text(
            'إيقاف المنتج',
            style: Theme.of(dialogContext).textTheme.titleMedium?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
          ),
          content: Text(
            'سيتم إيقاف "${product.name}" ولن يظهر في القوائم. تبقى سجلات المبيعات السابقة. هل تريد المتابعة؟',
            style: Theme.of(dialogContext).textTheme.bodyMedium,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text(
                'إيقاف',
                style: TextStyle(color: AppColors.error),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await InventoryApiRepository().deactivateProduct(product.id);
      if (!mounted) return;
      showBrandSnackBar(
        context,
        'تم إيقاف المنتج',
        type: BrandSnackType.success,
      );
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    }
  }

  /// تصفية التصنيف تُطبّق محليًا فوق نتائج الخادم (بحث + منخفض).
  List<Product> get _filtered {
    if (_categoryFilter < 0) return _products;
    final ProductCategory category = ProductCategory.values[_categoryFilter];
    return _products
        .where((Product product) => product.category == category)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: _buildBody(),
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _products.isEmpty) {
      return const LoadingShimmer(showHeader: true);
    }
    if (_error != null && _products.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: _load,
      child: _buildContent(),
    );
  }

  Widget? _buildFab() {
    // زرّ «منتج جديد» يظهر فقط لمن يملك صلاحية تعديل المنتجات.
    if (!AppPermissions.canCurrent(AppAction.editProduct)) return null;

    return FloatingActionButton.extended(
      heroTag: 'fab_inventory',
      onPressed: _openProductForm,
      backgroundColor: AppColors.teal,
      foregroundColor: Colors.white,
      elevation: 3,
      highlightElevation: 3,
      extendedPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radius),
      ),
      icon: const Icon(Icons.add_rounded, size: 20),
      label: Text(
        'منتج جديد',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildContent() {
    final List<Product> products = _filtered;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      children: <Widget>[
        _buildHeader(),
        const SizedBox(height: AppSpacing.md),
        BrandTextField(
          compact: true,
          label: 'بحث',
          hint: 'ابحث عن منتج بالاسم',
          controller: _searchController,
          prefixIcon: Icons.search_rounded,
          onChanged: _onSearchChanged,
        ),
        const SizedBox(height: AppSpacing.md),
        _ChoiceChipRow(
          options: _stockFilters,
          selectedIndex: _stockFilter,
          onSelected: (int index) {
            if (index == _stockFilter) return;
            setState(() => _stockFilter = index);
            _load();
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        _ChoiceChipRow(
          options: _categoryFilters,
          selectedIndex: _categoryFilter,
          allowDeselect: true,
          onSelected: (int index) => setState(
            () => _categoryFilter = index == _categoryFilter ? -1 : index,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (products.isEmpty)
          const EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'لا توجد منتجات مطابقة',
            message: 'جرّب تغيير البحث أو التصفية.',
          )
        else
          for (int i = 0; i < products.length; i++) ...<Widget>[
            ProductTile(
              product: products[i],
              onTap: () => _showProductDetails(products[i]),
            ),
            if (i != products.length - 1)
              const SizedBox(height: AppSpacing.sm + 4),
          ],
      ],
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;
    final bool canEdit = AppPermissions.canCurrent(AppAction.editProduct);

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'المخزون',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text('المنتجات والكميات', style: text.bodySmall),
            ],
          ),
        ),
        if (canEdit) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          _HeaderIconButton(
            icon: Icons.add_rounded,
            onTap: _openProductForm,
          ),
        ],
      ],
    );
  }

  void _showProductDetails(Product product) {
    final StockStatus status =
        stockStatusOf(product.currentStock, product.minStock);
    final bool canEdit = AppPermissions.canCurrent(AppAction.editProduct);
    final bool canAdjust = AppPermissions.canCurrent(AppAction.adjustStock);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (BuildContext sheetContext) {
        final TextTheme text = Theme.of(sheetContext).textTheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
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
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            product.name,
                            style: text.titleLarge?.copyWith(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${product.category.label} · ${product.unit}',
                            style: text.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    StockStatusBadge(status: status),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                _DetailRow(
                  label: 'الكمية الحالية',
                  value: '${product.currentStock} ${product.unit}',
                ),
                _DetailRow(
                  label: 'الحد الأدنى',
                  value: '${product.minStock} ${product.unit}',
                ),
                _DetailRow(
                  label: 'سعر التكلفة',
                  value: formatCurrency(product.costPrice),
                ),
                _DetailRow(
                  label: 'سعر البيع',
                  value: formatCurrency(product.sellingPrice),
                ),
                if (canAdjust) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  BrandButton(
                    label: 'تعديل الكمية',
                    icon: Icons.tune_rounded,
                    variant: BrandButtonVariant.outlined,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _openAdjustStock(product);
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                BrandButton(
                  label: 'سجل الحركات',
                  icon: Icons.history_rounded,
                  variant: BrandButtonVariant.outlined,
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openMovements(product);
                  },
                ),
                if (canEdit) ...<Widget>[
                  const SizedBox(height: AppSpacing.lg),
                  BrandButton(
                    label: 'تعديل المنتج',
                    icon: Icons.edit_outlined,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _openProductForm(product: product);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm + 4),
                  BrandButton(
                    label: 'إيقاف المنتج',
                    icon: Icons.block_rounded,
                    variant: BrandButtonVariant.ghost,
                    onPressed: () {
                      Navigator.of(sheetContext).pop();
                      _confirmDeactivate(product);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        children: <Widget>[
          Text(label, style: text.bodySmall),
          const Spacer(),
          Text(
            value,
            style: text.titleSmall?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// صف شرائح اختيار أفقي (يُستخدم لتصفية الحالة والتصنيف).
class _ChoiceChipRow extends StatelessWidget {
  const _ChoiceChipRow({
    required this.options,
    required this.selectedIndex,
    required this.onSelected,
    this.allowDeselect = false,
  });

  final List<String> options;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool allowDeselect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        itemCount: options.length,
        separatorBuilder: (BuildContext context, int index) =>
            const SizedBox(width: AppSpacing.sm),
        itemBuilder: (BuildContext context, int index) {
          final bool selected = index == selectedIndex;
          return GestureDetector(
            onTap: () => onSelected(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: selected ? AppColors.teal : AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
                border: Border.all(
                  color: selected ? AppColors.teal : AppColors.border,
                ),
                boxShadow: selected ? AppColors.softShadow : null,
              ),
              child: Text(
                options[index],
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? Colors.white : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
          border: Border.all(color: AppColors.border),
          boxShadow: AppColors.softShadow,
        ),
        child: Icon(icon, size: 21, color: AppColors.navy),
      ),
    );
  }
}
