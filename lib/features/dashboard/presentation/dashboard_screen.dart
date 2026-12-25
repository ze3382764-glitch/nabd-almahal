// features/dashboard/presentation/dashboard_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/storage/app_prefs.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../../../core/widgets/section_header.dart';
import '../../reports/data/models/report_models.dart';
import '../../reports/data/repositories/reports_repository.dart';
import '../data/models/dashboard_models.dart';
import '../data/repositories/dashboard_repository.dart';
import 'widgets/kpi_card.dart';
import 'widgets/low_stock_alert_card.dart';
import 'widgets/profit_chart_card.dart';
import 'widgets/recent_sales_list.dart';

/// الشاشة الرئيسية (نبض المحل): نظرة فورية على أداء المحل اليومي.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.onGoToSales,
    this.onGoToInventory,
    this.onGoToAlerts,
  });

  /// يُستدعى عند طلب الانتقال إلى تبويب المبيعات.
  final VoidCallback? onGoToSales;

  /// يُستدعى عند طلب الانتقال إلى تبويب المخزون.
  final VoidCallback? onGoToInventory;

  /// يُستدعى عند طلب الانتقال إلى تبويب التنبيهات.
  final VoidCallback? onGoToAlerts;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DashboardRepository _repository = DashboardApiRepository();
  final ReportsRepository _reportsRepository = ReportsApiRepository();

  bool _isLoading = true;
  String? _error;
  DashboardSummary _data = DashboardSummary.empty;

  /// صافي ربح اليوم (بعد خصم المصروفات) من `GET /reports/net_profit`.
  double _todayNetProfit = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final DashboardSummary data = await _repository.fetchSummary();

      // صافي الربح اليومي: عنصر ثانوي، وفشله لا يُسقط اللوحة كاملة.
      final String today = formatApiDate(DateTime.now());
      double todayNetProfit = 0;
      try {
        final NetProfitReport report =
            await _reportsRepository.fetchNetProfit(from: today, to: today);
        todayNetProfit = report.netProfit;
      } on ApiException {
        todayNetProfit = 0;
      }

      if (!mounted) return;
      setState(() {
        _data = data;
        _todayNetProfit = todayNetProfit;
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

  /// يفتح شاشة الفاتورة الجديدة ثم يعيد تحميل اللوحة عند إنشاء فاتورة.
  Future<void> _openNewInvoice() async {
    final Object? created = await AppRoutes.goSaleForm(context);
    if (created == true) _load();
  }

  /// يبني مؤشّرات الأداء من بيانات الـ API (بلا نسب تغيّر: الخادم لا يوفّرها).
  List<DashboardKpi> _kpisFrom(DashboardSummary data) {
    return <DashboardKpi>[
      DashboardKpi(
        title: 'مبيعات اليوم',
        value: formatCurrency(data.todaySales),
        icon: Icons.payments_outlined,
      ),
      DashboardKpi(
        title: 'أرباح اليوم',
        value: formatCurrency(data.todayProfit),
        icon: Icons.trending_up_rounded,
      ),
      DashboardKpi(
        title: 'عدد الفواتير',
        value: '${data.todayInvoicesCount} فاتورة',
        icon: Icons.receipt_long_outlined,
      ),
      DashboardKpi(
        title: 'أصناف منخفضة',
        value: '${data.lowStockCount} منتج',
        icon: Icons.inventory_2_outlined,
      ),
    ];
  }

  Color _accentFor(int index) {
    switch (index) {
      case 2:
        return AppColors.info;
      case 3:
        return AppColors.warning;
      default:
        return AppColors.teal;
    }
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
    if (_isLoading) return const LoadingShimmer(showHeader: true);
    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: _load,
      child: _buildContent(),
    );
  }

  Widget? _buildFab() {
    // زرّ «فاتورة جديدة» يظهر فقط لمن يملك صلاحية إنشاء فاتورة.
    if (!AppPermissions.canCurrent(AppAction.createSale)) return null;

    return FloatingActionButton.extended(
      heroTag: 'fab_dashboard',
      onPressed: _openNewInvoice,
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
        'فاتورة جديدة',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildContent() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
        96,
      ),
      children: <Widget>[
        _buildGreeting(),
        const SizedBox(height: AppSpacing.lg),
        _buildKpiGrid(_kpisFrom(_data)),
        const SizedBox(height: AppSpacing.md),
        _buildNetProfitCard(),
        const SizedBox(height: AppSpacing.md),
        ProfitChartCard(points: _data.weeklyProfit),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          title: 'تنبيهات المخزون',
          actionLabel: 'عرض الكل',
          onAction: widget.onGoToAlerts,
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        _buildLowStock(),
        const SizedBox(height: AppSpacing.lg),
        SectionHeader(
          title: 'آخر الفواتير',
          actionLabel: 'عرض الكل',
          onAction: widget.onGoToSales,
        ),
        const SizedBox(height: AppSpacing.sm + 4),
        if (_data.recentSales.isEmpty)
          const EmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'لا فواتير بعد',
            message: 'ستظهر آخر الفواتير هنا فور تسجيل أول عملية بيع.',
          )
        else
          RecentSalesList(sales: _data.recentSales),
      ],
    );
  }

  Widget _buildGreeting() {
    final TextTheme text = Theme.of(context).textTheme;
    final String name = AppPrefs.fullName?.trim() ?? '';

    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                name.isEmpty ? 'مرحبًا بك' : 'صباح الخير، $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.headlineSmall?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text('هذا نبض محلك اليوم', style: text.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        _NotificationBell(onTap: widget.onGoToAlerts),
        const SizedBox(width: AppSpacing.sm + 2),
        _InitialsAvatar(initials: _initialsOf(name)),
      ],
    );
  }

  /// بطاقة صغيرة لصافي الربح اليومي (بعد خصم تكلفة البضاعة والمصروفات).
  Widget _buildNetProfitCard() {
    final TextTheme text = Theme.of(context).textTheme;
    final bool isPositive = _todayNetProfit >= 0;
    final Color accent = isPositive ? AppColors.success : AppColors.error;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(Icons.savings_outlined, size: 22, color: accent),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'صافي الربح اليوم',
                  style: text.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text('بعد خصم التكلفة والمصروفات', style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Text(
            formatCurrency(_todayNetProfit),
            style: text.titleMedium?.copyWith(
              color: accent,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKpiGrid(List<DashboardKpi> kpis) {
    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < kpis.length; i += 2) {
      final bool hasSecond = i + 1 < kpis.length;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: KpiCard(kpi: kpis[i], accent: _accentFor(i))),
              const SizedBox(width: AppSpacing.md),
              if (hasSecond)
                Expanded(
                  child: KpiCard(kpi: kpis[i + 1], accent: _accentFor(i + 1)),
                )
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
      if (i + 2 < kpis.length) {
        rows.add(const SizedBox(height: AppSpacing.md));
      }
    }
    return Column(children: rows);
  }

  Widget _buildLowStock() {
    if (_data.lowStock.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'لا توجد تنبيهات',
        message: 'كل الأصناف ضمن الحد الآمن للمخزون.',
      );
    }
    return Column(
      children: <Widget>[
        for (int i = 0; i < _data.lowStock.length; i++) ...<Widget>[
          LowStockAlertCard(
            item: _data.lowStock[i],
            onTap: widget.onGoToInventory,
          ),
          if (i != _data.lowStock.length - 1)
            const SizedBox(height: AppSpacing.sm + 4),
        ],
      ],
    );
  }

  /// يستخرج الأحرف الأولى من الاسم لعرضها في الصورة الرمزية.
  String _initialsOf(String name) {
    if (name.isEmpty) return '؟';
    final List<String> parts =
        name.split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}';
    final String first = parts.first;
    return first.length >= 2 ? first.substring(0, 2) : first;
  }
}

/// أيقونة الجرس مع نقطة حمراء صغيرة تشير إلى وجود تنبيهات.
class _NotificationBell extends StatelessWidget {
  const _NotificationBell({this.onTap});

  /// يُستدعى عند الضغط (الانتقال إلى تبويب التنبيهات).
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap ??
          () => showBrandSnackBar(
                context,
                'لا توجد تنبيهات جديدة حالياً',
                type: BrandSnackType.info,
              ),
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 2),
              border: Border.all(color: AppColors.border),
              boxShadow: AppColors.softShadow,
            ),
            child: const Icon(
              Icons.notifications_none_rounded,
              size: 21,
              color: AppColors.navy,
            ),
          ),
          Positioned(
            top: 9,
            right: 10,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.surface, width: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// صورة رمزية دائرية بالأحرف الأولى (بلا صورة شبكية).
class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.navy,
        shape: BoxShape.circle,
        boxShadow: AppColors.softShadow,
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.textOnDark,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}
