// features/reports/presentation/reports_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../../../core/widgets/section_header.dart';
import '../../forbidden/presentation/forbidden_screen.dart';
import '../data/models/report_models.dart';
import '../data/repositories/reports_repository.dart';
import 'widgets/sales_by_day_chart_card.dart';

/// شاشة التقارير (UC-05): ملخّص فترة زمنية + مخطّط المبيعات اليومية +
/// الأكثر مبيعًا. متاحة للأدوار التي تملك صلاحية `viewReports`.
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportsRepository _repository = ReportsApiRepository();

  late DateTime _from;
  late DateTime _to;

  bool _isLoading = true;
  String? _error;

  ReportSummary _summary = ReportSummary.empty;
  List<SalesByDayPoint> _points = const <SalesByDayPoint>[];
  List<TopProduct> _topProducts = const <TopProduct>[];

  @override
  void initState() {
    super.initState();
    final DateTime now = DateTime.now();
    _from = DateTime(now.year, now.month, 1); // أول الشهر الحالي.
    _to = now;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final String from = formatApiDate(_from);
    final String to = formatApiDate(_to);

    try {
      final List<dynamic> results = await Future.wait<dynamic>(<Future<dynamic>>[
        _repository.fetchSummary(from: from, to: to),
        _repository.fetchSalesByDay(from: from, to: to),
        _repository.fetchTopProducts(from: from, to: to, orderBy: 'value'),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as ReportSummary;
        _points = results[1] as List<SalesByDayPoint>;
        _topProducts = results[2] as List<TopProduct>;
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

  Future<void> _pickRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: DateTimeRange(start: _from, end: _to),
      helpText: 'اختر الفترة',
      saveText: 'تأكيد',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _from = picked.start;
      _to = picked.end;
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (!AppPermissions.canCurrent(AppAction.viewReports)) {
      return const ForbiddenScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const LoadingShimmer(showHeader: true);
    if (_error != null) {
      return Column(
        children: <Widget>[
          _buildHeader(),
          Expanded(child: ErrorState(message: _error!, onRetry: _load)),
        ],
      );
    }

    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.xl,
        ),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: AppSpacing.lg),
          _buildPeriodSelector(),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: 'ملخّص الفترة', icon: Icons.summarize_outlined),
          const SizedBox(height: AppSpacing.sm + 4),
          _buildSummaryGrid(),
          const SizedBox(height: AppSpacing.lg),
          if (_points.isEmpty)
            const EmptyState(
              icon: Icons.show_chart_rounded,
              title: 'لا مبيعات في هذه الفترة',
              message: 'ستظهر حركة المبيعات اليومية هنا عند تسجيل فواتير.',
            )
          else
            SalesByDayChartCard(
              points: _points,
              badgeLabel: '${_summary.invoiceCount} فاتورة',
            ),
          const SizedBox(height: AppSpacing.lg),
          SectionHeader(title: 'الأكثر مبيعًا', icon: Icons.local_fire_department_outlined),
          const SizedBox(height: AppSpacing.sm + 4),
          _buildTopProducts(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;
    final bool canPop = Navigator.of(context).canPop();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (canPop)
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
        Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'التقارير',
                    style: text.headlineSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('تحليل أداء مبيعاتك وأرباحك', style: text.bodySmall),
                ],
              ),
            ),
            IconButton(
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
              color: AppColors.navy,
              tooltip: 'تحديث',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPeriodSelector() {
    final TextTheme text = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: _pickRange,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
        child: Row(
          children: <Widget>[
            const Icon(
              Icons.date_range_rounded,
              size: 20,
              color: AppColors.tealDark,
            ),
            const SizedBox(width: AppSpacing.sm + 2),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'الفترة',
                    style: text.labelSmall?.copyWith(color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDate(_from)}  —  ${formatDate(_to)}',
                    style: text.titleSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.expand_more_rounded,
              size: 22,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryGrid() {
    final List<_SummaryData> cards = <_SummaryData>[
      _SummaryData(
        title: 'عدد الفواتير',
        value: '${_summary.invoiceCount}',
        icon: Icons.receipt_long_outlined,
        accent: AppColors.info,
      ),
      _SummaryData(
        title: 'متوسط الفاتورة',
        value: formatCurrency(_summary.avgInvoice),
        icon: Icons.calculate_outlined,
        accent: AppColors.info,
      ),
      _SummaryData(
        title: 'إجمالي المبيعات',
        value: formatCurrency(_summary.totalSales),
        icon: Icons.payments_outlined,
        accent: AppColors.teal,
      ),
      _SummaryData(
        title: 'إجمالي الأرباح',
        value: formatCurrency(_summary.totalProfit),
        icon: Icons.trending_up_rounded,
        accent: AppColors.teal,
      ),
      _SummaryData(
        title: 'إجمالي المصروفات',
        value: formatCurrency(_summary.totalExpenses),
        icon: Icons.account_balance_wallet_outlined,
        accent: AppColors.warning,
      ),
      _SummaryData(
        title: 'صافي الربح',
        value: formatCurrency(_summary.netProfit),
        icon: Icons.savings_outlined,
        accent: _summary.netProfit >= 0 ? AppColors.success : AppColors.error,
      ),
    ];

    final List<Widget> rows = <Widget>[];
    for (int i = 0; i < cards.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _SummaryCard(data: cards[i])),
              const SizedBox(width: AppSpacing.md),
              if (i + 1 < cards.length)
                Expanded(child: _SummaryCard(data: cards[i + 1]))
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
      if (i + 2 < cards.length) rows.add(const SizedBox(height: AppSpacing.md));
    }
    return Column(children: rows);
  }

  Widget _buildTopProducts() {
    if (_topProducts.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'لا بيانات بيع بعد',
        message: 'ستظهر الأصناف الأكثر مبيعًا هنا بعد تسجيل الفواتير.',
      );
    }

    return Column(
      children: <Widget>[
        for (int i = 0; i < _topProducts.length; i++) ...<Widget>[
          _TopProductTile(rank: i + 1, product: _topProducts[i]),
          if (i != _topProducts.length - 1)
            const SizedBox(height: AppSpacing.sm + 4),
        ],
      ],
    );
  }
}

/// بيانات بطاقة ملخّص واحدة.
class _SummaryData {
  const _SummaryData({
    required this.title,
    required this.value,
    required this.icon,
    required this.accent,
  });

  final String title;
  final String value;
  final IconData icon;
  final Color accent;
}

/// بطاقة مؤشّر صغيرة (تسمية + قيمة + أيقونة ملوّنة).
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.data});

  final _SummaryData data;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: data.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(data.icon, size: 19, color: data.accent),
          ),
          const SizedBox(height: AppSpacing.sm + 4),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(data.title, style: text.labelSmall),
        ],
      ),
    );
  }
}

/// صف منتج ضمن الأكثر مبيعًا، مع رتبة وقيمة مبيعاته.
class _TopProductTile extends StatelessWidget {
  const _TopProductTile({required this.rank, required this.product});

  final int rank;
  final TopProduct product;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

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
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.tealSoft,
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Text(
              '$rank',
              style: text.labelLarge?.copyWith(
                color: AppColors.tealDark,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  product.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'بيع ${formatNumber(product.quantitySold)} وحدة',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                formatCurrency(product.totalRevenue),
                style: text.labelLarge?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'ربح ${formatCurrency(product.totalProfit)}',
                style: text.labelSmall?.copyWith(color: AppColors.success),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
