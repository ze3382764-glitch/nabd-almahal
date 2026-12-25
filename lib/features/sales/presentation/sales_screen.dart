// features/sales/presentation/sales_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../data/models/sales_models.dart';
import '../data/repositories/sales_repository.dart';
import 'widgets/invoice_card.dart';
import 'widgets/sales_filter_chips.dart';

/// شاشة المبيعات والفواتير: ملخّص سريع، شرائح تصفية، وقائمة الفواتير.
class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  static const List<String> _filters = <String>[
    'اليوم',
    'هذا الأسبوع',
    'هذا الشهر',
    'الكل',
  ];

  final SalesRepository _repository = SalesApiRepository();
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _error;
  bool _searchOpen = false;
  int _selectedFilter = 2; // الافتراضي: هذا الشهر
  List<Invoice> _invoices = const <Invoice>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  /// المدى الزمني المقابل لشريحة التصفية (يُمرَّر إلى الواجهة كـ from/to).
  ({String? from, String? to}) _rangeFor(int index) {
    final DateTime now = DateTime.now();
    switch (index) {
      case 0: // اليوم
        final String today = formatApiDate(now);
        return (from: today, to: today);
      case 1: // هذا الأسبوع (يبدأ السبت)
        final int daysSinceSaturday = (now.weekday - 6) % 7;
        final DateTime start = now.subtract(Duration(days: daysSinceSaturday));
        return (from: formatApiDate(start), to: formatApiDate(now));
      case 2: // هذا الشهر
        final DateTime first = DateTime(now.year, now.month, 1);
        final DateTime last = DateTime(now.year, now.month + 1, 0);
        return (from: formatApiDate(first), to: formatApiDate(last));
      default: // الكل
        return (from: null, to: null);
    }
  }

  String get _summaryLabel {
    switch (_selectedFilter) {
      case 0:
        return 'إجمالي اليوم';
      case 1:
        return 'إجمالي الأسبوع';
      case 2:
        return 'إجمالي الشهر';
      default:
        return 'الإجمالي';
    }
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    final ({String? from, String? to}) range = _rangeFor(_selectedFilter);
    try {
      final List<Invoice> data = await _repository.fetchInvoices(
        from: range.from,
        to: range.to,
      );
      if (!mounted) return;
      setState(() {
        _invoices = data;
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

  Future<void> _openSaleForm() async {
    final Object? created = await AppRoutes.goSaleForm(context);
    if (created == true) _load();
  }

  /// تصفية البحث تُطبّق محليًا فوق نتائج الخادم (المدى الزمني يُطلب من الواجهة).
  List<Invoice> get _filtered {
    final String query = _searchController.text.trim();
    if (query.isEmpty) return _invoices;
    return _invoices
        .where((Invoice invoice) =>
            invoice.invoiceNumber.contains(query) ||
            invoice.customerName.contains(query))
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
    if (_isLoading && _invoices.isEmpty) {
      return const LoadingShimmer(showHeader: true);
    }
    if (_error != null && _invoices.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.teal,
      backgroundColor: AppColors.surface,
      child: _buildContent(),
    );
  }

  Widget? _buildFab() {
    // زرّ «فاتورة» يظهر فقط لمن يملك صلاحية إنشاء فاتورة.
    if (!AppPermissions.canCurrent(AppAction.createSale)) return null;

    return FloatingActionButton.extended(
      heroTag: 'fab_sales',
      onPressed: _openSaleForm,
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
        'فاتورة',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildContent() {
    final List<Invoice> invoices = _filtered;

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
        if (_searchOpen) ...<Widget>[
          const SizedBox(height: AppSpacing.md),
          BrandTextField(
            compact: true,
            label: 'بحث',
            hint: 'ابحث برقم الفاتورة أو اسم العميل',
            controller: _searchController,
            prefixIcon: Icons.search_rounded,
            onChanged: (_) => setState(() {}),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        _buildSummary(),
        const SizedBox(height: AppSpacing.md),
        SalesFilterChips(
          options: _filters,
          selectedIndex: _selectedFilter,
          onSelected: (int index) {
            if (index == _selectedFilter) return;
            setState(() => _selectedFilter = index);
            _load();
          },
        ),
        const SizedBox(height: AppSpacing.md),
        if (invoices.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'لا توجد فواتير مطابقة',
            message: 'جرّب تغيير شرائح التصفية.',
          )
        else
          for (int i = 0; i < invoices.length; i++) ...<Widget>[
            InvoiceCard(
              invoice: invoices[i],
              onMore: () => showBrandSnackBar(
                context,
                'خيارات الفاتورة قريباً',
                type: BrandSnackType.info,
              ),
            ),
            if (i != invoices.length - 1)
              const SizedBox(height: AppSpacing.sm + 4),
          ],
      ],
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'المبيعات',
                style: text.headlineSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text('إدارة الفواتير اليومية', style: text.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _HeaderIconButton(
          icon: Icons.search_rounded,
          active: _searchOpen,
          onTap: () => setState(() => _searchOpen = !_searchOpen),
        ),
        const SizedBox(width: AppSpacing.sm),
        _HeaderIconButton(
          icon: Icons.tune_rounded,
          onTap: () => showBrandSnackBar(
            context,
            'استخدم شرائح التصفية أسفل الشاشة',
            type: BrandSnackType.info,
          ),
        ),
      ],
    );
  }

  Widget _buildSummary() {
    // نستثني الفواتير الملغاة من المجاميع.
    final List<Invoice> valid = _invoices
        .where((Invoice invoice) => invoice.status != InvoiceStatus.cancelled)
        .toList();
    final double total =
        valid.fold<double>(0, (double sum, Invoice i) => sum + i.total);
    final int count = valid.length;
    final double average = count == 0 ? 0 : total / count;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: IntrinsicHeight(
        child: Row(
          children: <Widget>[
            Expanded(
              child: _SummaryStat(
                value: formatCurrency(total),
                label: _summaryLabel,
              ),
            ),
            const _SummaryDivider(),
            Expanded(
              child: _SummaryStat(value: '$count', label: 'عدد الفواتير'),
            ),
            const _SummaryDivider(),
            Expanded(
              child: _SummaryStat(
                value: formatCurrency(average),
                label: 'متوسط الفاتورة',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.titleSmall?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(label, style: text.bodySmall),
      ],
    );
  }
}

class _SummaryDivider extends StatelessWidget {
  const _SummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      color: AppColors.border,
      margin: const EdgeInsets.symmetric(vertical: 2),
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    this.onTap,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: active ? AppColors.teal : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
          border: Border.all(color: active ? AppColors.teal : AppColors.border),
          boxShadow: AppColors.softShadow,
        ),
        child: Icon(
          icon,
          size: 21,
          color: active ? Colors.white : AppColors.navy,
        ),
      ),
    );
  }
}
