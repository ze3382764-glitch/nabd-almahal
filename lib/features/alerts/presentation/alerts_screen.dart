// features/alerts/presentation/alerts_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../../forbidden/presentation/forbidden_screen.dart';
import '../data/models/alert_model.dart';
import '../data/repositories/alerts_repository.dart';

/// شاشة تنبيهات المخزون (UC-06): قائمة التنبيهات مع تعليمها كمقروءة،
/// وتحديث يدوي، وفحص المخزون لمن يملك صلاحية تعديل المخزون.
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key, this.onCountChanged});

  /// يُستدعى بعد أي تغيير في عدد التنبيهات غير المقروءة (لتحديث الشارة).
  final ValueChanged<int>? onCountChanged;

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final AlertsRepository _repository = AlertsApiRepository();

  bool _isLoading = true;
  String? _error;
  List<StockAlert> _alerts = const <StockAlert>[];
  bool _scanning = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _error = null;
      });
    }
    try {
      final List<StockAlert> alerts = await _repository.fetchAlerts();
      if (!mounted) return;
      setState(() {
        _alerts = alerts;
        _isLoading = false;
        _error = null;
      });
      widget.onCountChanged?.call(_unreadCount(alerts));
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _isLoading = false;
      });
    }
  }

  int _unreadCount(List<StockAlert> alerts) =>
      alerts.where((StockAlert a) => !a.isRead).length;

  Future<void> _markRead(StockAlert alert) async {
    if (alert.isRead) return;
    // تحديث تفاؤلي واجهةً، ثم إرسال الطلب.
    setState(() {
      _alerts = _alerts
          .map((StockAlert a) =>
              a.id == alert.id ? a.copyWith(isRead: true) : a)
          .toList(growable: false);
    });
    widget.onCountChanged?.call(_unreadCount(_alerts));

    try {
      await _repository.markRead(alert.id);
    } on ApiException catch (error) {
      if (!mounted) return;
      // إرجاع الحالة عند الفشل.
      setState(() {
        _alerts = _alerts
            .map((StockAlert a) =>
                a.id == alert.id ? a.copyWith(isRead: false) : a)
            .toList(growable: false);
      });
      widget.onCountChanged?.call(_unreadCount(_alerts));
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    }
  }

  Future<void> _scan() async {
    if (_scanning) return;
    setState(() => _scanning = true);
    try {
      final int created = await _repository.scan();
      if (!mounted) return;
      showBrandSnackBar(
        context,
        created > 0
            ? 'تم إنشاء $created تنبيه نقص مخزون'
            : 'لا توجد تنبيهات جديدة — المخزون ضمن الحد الآمن',
        type: created > 0 ? BrandSnackType.warning : BrandSnackType.success,
      );
      await _load(silent: true);
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AppPermissions.canCurrent(AppAction.viewAlerts)) {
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
          if (_alerts.isEmpty)
            const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'لا توجد تنبيهات',
              message: 'كل الأصناف ضمن الحد الآمن للمخزون.',
            )
          else
            for (int i = 0; i < _alerts.length; i++) ...<Widget>[
              _AlertTile(
                alert: _alerts[i],
                onTap: () => _markRead(_alerts[i]),
              ),
              if (i != _alerts.length - 1)
                const SizedBox(height: AppSpacing.sm + 4),
            ],
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;
    final bool canPop = Navigator.of(context).canPop();
    final bool canScan = AppPermissions.canCurrent(AppAction.adjustStock);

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
                    'التنبيهات',
                    style: text.headlineSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('متابعة تنبيهات نقص المخزون', style: text.bodySmall),
                ],
              ),
            ),
            if (canScan)
              IconButton(
                onPressed: _scanning ? null : _scan,
                icon: _scanning
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : const Icon(Icons.radar_rounded),
                color: AppColors.tealDark,
                tooltip: 'فحص المخزون',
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
}

/// عنصر تنبيه واحد: أيقونة ملوّنة + رسالة + زمن نسبي، ونقطة لغير المقروء.
class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert, required this.onTap});

  final StockAlert alert;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool unread = !alert.isRead;
    final Color accent = unread ? AppColors.warning : AppColors.textMuted;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radius),
          border: Border.all(
            color: unread ? AppColors.warning.withValues(alpha: 0.5) : AppColors.border,
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: Icon(
                Icons.warning_amber_rounded,
                size: 20,
                color: accent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          alert.productName.isEmpty
                              ? alert.typeLabel
                              : alert.productName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            color: AppColors.navy,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (unread)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.error,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(alert.message, style: text.bodySmall),
                  const SizedBox(height: 6),
                  Row(
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceMuted,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          alert.typeLabel,
                          style: text.labelSmall?.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        alert.createdAt == null
                            ? ''
                            : formatRelativeTime(alert.createdAt!),
                        style: text.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
