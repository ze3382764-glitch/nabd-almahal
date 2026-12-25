// features/inventory/presentation/product_form_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../data/models/product_model.dart';
import '../data/repositories/inventory_repository.dart';

/// شاشة إنشاء/تعديل منتج.
///
/// • وضع الإنشاء: بلا [initialProduct] → `POST /products`.
/// • وضع التعديل: بتمرير [initialProduct] → `PUT /products/{id}` (بلا تعديل المخزون).
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.initialProduct});

  /// المنتج المُراد تعديله؛ `null` يعني وضع الإنشاء.
  final Product? initialProduct;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  /// تصنيفات احتياطية عند تعذّر جلب التصنيفات من الخادم (بلا معرّف).
  static const List<String> _fallbackCategories = <String>[
    'مواد غذائية',
    'مشروبات',
    'منظفات',
    'أخرى',
  ];

  final InventoryRepository _repository = InventoryApiRepository();

  late final TextEditingController _skuController;
  late final TextEditingController _nameController;
  late final TextEditingController _unitController;
  late final TextEditingController _costController;
  late final TextEditingController _sellingController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _barcodeController;

  List<CategoryOption> _categories = const <CategoryOption>[];
  CategoryOption? _selectedCategory;

  String? _skuError;
  String? _nameError;
  String? _unitError;
  String? _costError;
  String? _sellingError;
  String? _stockError;
  String? _minStockError;
  bool _saving = false;

  bool get _isEdit => widget.initialProduct != null;

  @override
  void initState() {
    super.initState();
    final Product? p = widget.initialProduct;

    _skuController = TextEditingController(text: p?.sku ?? '');
    _nameController = TextEditingController(text: p?.name ?? '');
    _unitController = TextEditingController(text: p?.unit ?? 'قطعة');
    _costController =
        TextEditingController(text: p == null ? '' : _num(p.costPrice));
    _sellingController =
        TextEditingController(text: p == null ? '' : _num(p.sellingPrice));
    _stockController =
        TextEditingController(text: p == null ? '0' : '${p.currentStock}');
    _minStockController =
        TextEditingController(text: p == null ? '0' : '${p.minStock}');
    _barcodeController = TextEditingController(text: p?.barcode ?? '');

    _loadCategories();
  }

  @override
  void dispose() {
    _skuController.dispose();
    _nameController.dispose();
    _unitController.dispose();
    _costController.dispose();
    _sellingController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _barcodeController.dispose();
    super.dispose();
  }

  /// يحوّل رقمًا إلى نصّ بلا منازل عشرية زائدة.
  static String _num(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  Future<void> _loadCategories() async {
    List<CategoryOption> options = const <CategoryOption>[];
    try {
      options = await _repository.fetchCategories();
    } on ApiException {
      options = const <CategoryOption>[];
    }
    if (!mounted) return;

    // احتياط: التصنيفات المعروفة عند غياب بيانات الخادم.
    if (options.isEmpty) {
      options = _fallbackCategories
          .map((String name) => CategoryOption(id: null, name: name))
          .toList(growable: false);
    }

    setState(() {
      _categories = options;
      _selectedCategory = _matchCategory(options);
    });
  }

  /// يختار التصنيف المطابق للمنتج الحالي (عند التعديل).
  CategoryOption? _matchCategory(List<CategoryOption> options) {
    final Product? p = widget.initialProduct;
    if (p == null) return null;

    for (final CategoryOption option in options) {
      if (p.categoryId != null && option.id == p.categoryId) return option;
    }
    for (final CategoryOption option in options) {
      if (option.name == p.category.label) return option;
    }
    return null;
  }

  // ── التحقّق ────────────────────────────────────────────────────────────────
  String? _requireText(String value, String name) =>
      value.trim().isEmpty ? 'أدخل $name' : null;

  String? _nonNegative(String value, String name, {bool integer = false}) {
    final String v = value.trim();
    if (v.isEmpty) return 'أدخل $name';
    final num? parsed = integer ? int.tryParse(v) : num.tryParse(v);
    if (parsed == null) return 'أدخل رقمًا صحيحًا';
    if (parsed < 0) return '$name لا يمكن أن يكون سالبًا';
    return null;
  }

  bool _validate() {
    final String? skuError = _requireText(_skuController.text, 'رمز المنتج');
    final String? nameError = _requireText(_nameController.text, 'اسم المنتج');
    final String? unitError = _requireText(_unitController.text, 'الوحدة');
    final String? costError = _nonNegative(_costController.text, 'سعر التكلفة');
    final String? sellingError =
        _nonNegative(_sellingController.text, 'سعر البيع');
    final String? minStockError =
        _nonNegative(_minStockController.text, 'الحد الأدنى', integer: true);
    final String? stockError = _isEdit
        ? null
        : _nonNegative(_stockController.text, 'الكمية الحالية', integer: true);

    setState(() {
      _skuError = skuError;
      _nameError = nameError;
      _unitError = unitError;
      _costError = costError;
      _sellingError = sellingError;
      _minStockError = minStockError;
      _stockError = stockError;
    });

    return skuError == null &&
        nameError == null &&
        unitError == null &&
        costError == null &&
        sellingError == null &&
        minStockError == null &&
        stockError == null;
  }

  // ── الحفظ ──────────────────────────────────────────────────────────────────
  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;
    if (!_validate()) return;

    final ProductDraft draft = ProductDraft(
      sku: _skuController.text.trim(),
      name: _nameController.text.trim(),
      unit: _unitController.text.trim(),
      costPrice: num.tryParse(_costController.text.trim())?.toDouble() ?? 0,
      sellingPrice:
          num.tryParse(_sellingController.text.trim())?.toDouble() ?? 0,
      minStock: int.tryParse(_minStockController.text.trim()) ?? 0,
      categoryId: _selectedCategory?.id,
      barcode: _barcodeController.text.trim(),
      currentStock: int.tryParse(_stockController.text.trim()) ?? 0,
    );

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _repository.updateProduct(widget.initialProduct!.id, draft);
      } else {
        await _repository.createProduct(draft);
      }
      if (!mounted) return;
      showBrandSnackBar(
        context,
        _isEdit ? 'تم تحديث المنتج بنجاح' : 'تم إنشاء المنتج بنجاح',
        type: BrandSnackType.success,
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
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
                label: 'رمز المنتج (SKU)',
                hint: 'مثال: SKU-1001',
                controller: _skuController,
                prefixIcon: Icons.qr_code_2_rounded,
                errorText: _skuError,
                required: true,
                onChanged: (_) {
                  if (_skuError != null) setState(() => _skuError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'اسم المنتج',
                hint: 'مثال: أرز أبيض 5 كجم',
                controller: _nameController,
                prefixIcon: Icons.inventory_2_outlined,
                errorText: _nameError,
                required: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_nameError != null) setState(() => _nameError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              _CategorySelector(
                categories: _categories,
                value: _selectedCategory,
                onChanged: (CategoryOption? value) =>
                    setState(() => _selectedCategory = value),
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'الوحدة',
                hint: 'مثال: قطعة، كجم، علبة',
                controller: _unitController,
                prefixIcon: Icons.straighten_rounded,
                errorText: _unitError,
                required: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) {
                  if (_unitError != null) setState(() => _unitError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(
                    child: BrandTextField(
                      label: 'سعر التكلفة',
                      hint: '0',
                      controller: _costController,
                      prefixIcon: Icons.payments_outlined,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      errorText: _costError,
                      required: true,
                      onChanged: (_) {
                        if (_costError != null) setState(() => _costError = null);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: BrandTextField(
                      label: 'سعر البيع',
                      hint: '0',
                      controller: _sellingController,
                      prefixIcon: Icons.sell_outlined,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      errorText: _sellingError,
                      required: true,
                      onChanged: (_) {
                        if (_sellingError != null) {
                          setState(() => _sellingError = null);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md + 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (!_isEdit) ...<Widget>[
                    Expanded(
                      child: BrandTextField(
                        label: 'الكمية الحالية',
                        hint: '0',
                        controller: _stockController,
                        prefixIcon: Icons.warehouse_outlined,
                        keyboardType: TextInputType.number,
                        errorText: _stockError,
                        required: true,
                        onChanged: (_) {
                          if (_stockError != null) {
                            setState(() => _stockError = null);
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    child: BrandTextField(
                      label: 'الحد الأدنى',
                      hint: '0',
                      controller: _minStockController,
                      prefixIcon: Icons.trending_down_rounded,
                      keyboardType: TextInputType.number,
                      errorText: _minStockError,
                      required: true,
                      onChanged: (_) {
                        if (_minStockError != null) {
                          setState(() => _minStockError = null);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'الباركود (اختياري)',
                hint: 'مثال: 6221031467109',
                controller: _barcodeController,
                prefixIcon: Icons.barcode_reader,
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: AppSpacing.xl),
              BrandButton(
                label: _isEdit ? 'حفظ التعديلات' : 'إنشاء المنتج',
                icon: Icons.check_rounded,
                onPressed: _submit,
                isLoading: _saving,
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
          _isEdit ? 'تعديل المنتج' : 'منتج جديد',
          style: text.headlineMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _isEdit
              ? 'عدّل بيانات المنتج (المخزون يُضبط من شاشة المخزون)'
              : 'أدخل بيانات المنتج لإضافته إلى المخزون',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

/// قائمة منسدلة مخصّصة لاختيار تصنيف المنتج.
class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.categories,
    required this.value,
    required this.onChanged,
  });

  final List<CategoryOption> categories;
  final CategoryOption? value;
  final ValueChanged<CategoryOption?> onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'التصنيف',
          style: text.labelMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          height: AppSpacing.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<CategoryOption>(
              value: value,
              isExpanded: true,
              hint: Text(
                'بلا تصنيف',
                style: text.bodyLarge?.copyWith(color: AppColors.textMuted),
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radius),
              dropdownColor: AppColors.surface,
              icon: const Icon(
                Icons.expand_more_rounded,
                color: AppColors.textMuted,
              ),
              style: text.bodyLarge?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              items: <DropdownMenuItem<CategoryOption>>[
                for (final CategoryOption option in categories)
                  DropdownMenuItem<CategoryOption>(
                    value: option,
                    child: Text(option.name),
                  ),
              ],
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
