// features/inventory/presentation/movements_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../data/models/product_model.dart';
import '../data/repositories/inventory_repository.dart';

/// شاشة سجل حركات المخزون لمنتج، مع تصفية زمنية (من/إلى).
class MovementsScreen extends StatefulWidget {
  const MovementsScreen({super.key, required this.product});

  final Product product;

  @override
  State<MovementsScreen> createState() => _MovementsScreenState();
}

class _MovementsScreenState extends State<MovementsScreen> {
  final InventoryRepository _repository = InventoryApiRepository();

  bool _isLoading = true;
  String? _error;
  List<StockMovement> _movements = const <StockMovement>[];
  DateTime? _from;
  DateTime? _to;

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
      final List<StockMovement> data = await _repository.fetchMovements(
        widget.product.id,
        from: _from == null ? null : formatApiDate(_from!),
        to: _to == null ? null : formatApiDate(_to!),
      );
      if (!mounted) return;
      setState(() {
        _movements = data;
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

  Future<void> _pickDate({required bool isFrom}) async {
    final DateTime initial = (isFrom ? _from : _to) ?? DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isFrom) {
        _from = picked;
      } else {
        _to = picked;
      }
    });
    _load();
  }

  void _clearFilters() {
    setState(() {
      _from = null;
      _to = null;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            _buildHeader(),
            _buildFilters(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_forward_rounded),
            color: AppColors.navy,
            tooltip: 'رجوع',
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'سجل الحركات',
                  style: text.titleLarge?.copyWith(
                    color: AppColors.navy,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.product.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Row(
        children: <Widget>[
          Expanded(
            child: _DateChip(
              label: _from == null ? 'من تاريخ' : formatDate(_from!),
              active: _from != null,
              onTap: () => _pickDate(isFrom: true),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _DateChip(
              label: _to == null ? 'إلى تاريخ' : formatDate(_to!),
              active: _to != null,
              onTap: () => _pickDate(isFrom: false),
            ),
          ),
          if (_from != null || _to != null) ...<Widget>[
            const SizedBox(width: AppSpacing.sm),
            GestureDetector(
              onTap: _clearFilters,
              behavior: HitTestBehavior.opaque,
              child: Container(
                height: 40,
                width: 40,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _movements.isEmpty) {
      return const LoadingShimmer(showHeader: false, itemHeight: 78);
    }
    if (_error != null && _movements.isEmpty) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: _load,
      child: _movements.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const <Widget>[
                SizedBox(height: AppSpacing.xxl),
                EmptyState(
                  icon: Icons.history_rounded,
                  title: 'لا توجد حركات',
                  message: 'ستظهر حركات الإدخال والإخراج والجرد هنا.',
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppSpacing.md),
              itemCount: _movements.length,
              separatorBuilder: (BuildContext context, int index) =>
                  const SizedBox(height: AppSpacing.sm + 4),
              itemBuilder: (BuildContext context, int index) =>
                  _MovementTile(movement: _movements[index]),
            ),
    );
  }
}

class _MovementTile extends StatelessWidget {
  const _MovementTile({required this.movement});

  final StockMovement movement;

  ({Color color, IconData icon}) get _visual {
    switch (movement.type.toUpperCase()) {
      case 'IN':
        return (color: AppColors.success, icon: Icons.arrow_downward_rounded);
      case 'OUT':
        return (color: AppColors.error, icon: Icons.arrow_upward_rounded);
      default:
        return (color: AppColors.info, icon: Icons.tune_rounded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final ({Color color, IconData icon}) visual = _visual;
    final String quantity = movement.quantity == movement.quantity.roundToDouble()
        ? movement.quantity.toStringAsFixed(0)
        : movement.quantity.toString();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md - 2),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radius),
        border: Border.all(color: AppColors.border),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: visual.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
            ),
            child: Icon(visual.icon, size: 20, color: visual.color),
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
                        movement.typeLabel,
                        style: text.titleSmall?.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      quantity,
                      style: text.titleSmall?.copyWith(
                        color: visual.color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                if (movement.notes != null && movement.notes!.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    movement.notes!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        movement.date == null
                            ? ''
                            : formatInvoiceDateTime(movement.date!),
                        style: text.labelSmall,
                      ),
                    ),
                    if (movement.userName != null &&
                        movement.userName!.isNotEmpty)
                      Text(movement.userName!, style: text.labelSmall),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// شريحة تاريخ قابلة للنقر.
class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        decoration: BoxDecoration(
          color: active ? AppColors.tealSoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          border: Border.all(
            color: active ? AppColors.teal : AppColors.border,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: active ? AppColors.tealDark : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: active ? AppColors.tealDark : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
