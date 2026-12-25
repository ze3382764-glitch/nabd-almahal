// shell/main_shell.dart
import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/network/api_exception.dart';
import '../core/permissions/app_permissions.dart';
import '../features/alerts/data/repositories/alerts_repository.dart';
import '../features/alerts/presentation/alerts_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/inventory/presentation/inventory_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/sales/presentation/sales_screen.dart';
import '../features/settings/presentation/settings_screen.dart';

/// معرّفات التبويبات الممكنة (يُبنى الظاهر منها حسب صلاحيات الدور).
enum _TabId { dashboard, sales, inventory, alerts, reports, expenses, settings }

/// الهيكل الرئيسي: يبني التبويبات ديناميكيًا حسب صلاحيات الدور (RBAC)،
/// ويحتفظ بحالة كل تبويب عبر [IndexedStack]، مع شريط تنقّل سفلي مخصّص.
class MainShell extends StatefulWidget {
  const MainShell({super.key, this.initialIndex = 0});

  final int initialIndex;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index = widget.initialIndex;

  final AlertsRepository _alertsRepository = AlertsApiRepository();

  /// عدد التنبيهات غير المقروءة (شارة تبويب التنبيهات).
  int _alertsUnread = 0;

  /// الصلاحية المطلوبة لكل تبويب.
  static const Map<_TabId, AppAction> _tabAction = <_TabId, AppAction>{
    _TabId.dashboard: AppAction.viewDashboard,
    _TabId.sales: AppAction.viewSales,
    _TabId.inventory: AppAction.viewInventory,
    _TabId.alerts: AppAction.viewAlerts,
    _TabId.reports: AppAction.viewReports,
    _TabId.expenses: AppAction.viewExpenses,
    _TabId.settings: AppAction.viewSettings,
  };

  /// بيانات العرض لكل تبويب (الاسم والأيقونتان).
  static const Map<_TabId, _TabData> _tabData = <_TabId, _TabData>{
    _TabId.dashboard: _TabData(
      label: 'الرئيسية',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _TabId.sales: _TabData(
      label: 'المبيعات',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
    ),
    _TabId.inventory: _TabData(
      label: 'المخزون',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2_rounded,
    ),
    _TabId.alerts: _TabData(
      label: 'التنبيهات',
      icon: Icons.notifications_none_rounded,
      activeIcon: Icons.notifications_rounded,
    ),
    _TabId.reports: _TabData(
      label: 'التقارير',
      icon: Icons.bar_chart_outlined,
      activeIcon: Icons.bar_chart_rounded,
    ),
    _TabId.expenses: _TabData(
      label: 'المصروفات',
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
    ),
    _TabId.settings: _TabData(
      label: 'الإعدادات',
      icon: Icons.settings_outlined,
      activeIcon: Icons.settings_rounded,
    ),
  };

  /// التبويبات المسموح بها لدور المستخدم الحالي بالترتيب المعتمد.
  List<_TabId> get _visibleTabs {
    final List<_TabId> visible = _TabId.values
        .where((_TabId id) => AppPermissions.canCurrent(_tabAction[id]!))
        .toList();
    // احتياط: لا يخلو الهيكل من تبويب واحد على الأقل (الرئيسية دائمًا).
    return visible.isEmpty ? const <_TabId>[_TabId.dashboard] : visible;
  }

  void _select(int index) {
    if (_index == index) return;
    setState(() => _index = index);
    _refreshAlertsCount();
  }

  @override
  void initState() {
    super.initState();
    _refreshAlertsCount();
  }

  /// يجلب عدد التنبيهات غير المقروءة لتحديث شارة التبويب (خطأ صامت).
  Future<void> _refreshAlertsCount() async {
    if (!AppPermissions.canCurrent(AppAction.viewAlerts)) return;
    try {
      final int count = await _alertsRepository.fetchUnreadCount();
      if (!mounted || count == _alertsUnread) return;
      setState(() => _alertsUnread = count);
    } on ApiException {
      // نتجاهل الخطأ — الشارة عنصر ثانوي لا يستحقّ إزعاج المستخدم.
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<_TabId> tabs = _visibleTabs;
    final int index = _index.clamp(0, tabs.length - 1);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: index,
        children: <Widget>[
          for (final _TabId id in tabs) _screenFor(id, tabs),
        ],
      ),
      bottomNavigationBar: _BrandBottomBar(
        index: index,
        tabs: <_TabData>[
          for (final _TabId id in tabs) _tabData[id]!,
        ],
        badges: <int>[
          for (final _TabId id in tabs)
            id == _TabId.alerts ? _alertsUnread : 0,
        ],
        onSelected: _select,
      ),
    );
  }

  /// يبني شاشة التبويب، مع ربط تنقّل اللوحة الرئيسية إلى التبويبات المتاحة.
  Widget _screenFor(_TabId id, List<_TabId> tabs) {
    switch (id) {
      case _TabId.dashboard:
        final int salesIndex = tabs.indexOf(_TabId.sales);
        final int inventoryIndex = tabs.indexOf(_TabId.inventory);
        final int alertsIndex = tabs.indexOf(_TabId.alerts);
        return DashboardScreen(
          onGoToSales: salesIndex < 0 ? null : () => _select(salesIndex),
          onGoToInventory:
              inventoryIndex < 0 ? null : () => _select(inventoryIndex),
          onGoToAlerts: alertsIndex < 0 ? null : () => _select(alertsIndex),
        );
      case _TabId.sales:
        return const SalesScreen();
      case _TabId.inventory:
        return const InventoryScreen();
      case _TabId.alerts:
        return AlertsScreen(
          onCountChanged: (int count) {
            if (mounted && count != _alertsUnread) {
              setState(() => _alertsUnread = count);
            }
          },
        );
      case _TabId.reports:
        return const ReportsScreen();
      case _TabId.expenses:
        return const ExpensesScreen();
      case _TabId.settings:
        return const SettingsScreen();
    }
  }
}

/// شريط تنقّل سفلي مخصّص: خلفية بيضاء، حدّ علوي 1px، ومؤشّر علوي
/// رفيع للتبويب النشط بلون الإبراز.
class _BrandBottomBar extends StatelessWidget {
  const _BrandBottomBar({
    required this.index,
    required this.tabs,
    required this.badges,
    required this.onSelected,
  });

  final int index;
  final List<_TabData> tabs;

  /// شارات اختيارية لكل تبويب (0 = بلا شارة)، بنفس ترتيب [tabs].
  final List<int> badges;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < tabs.length; i++)
                Expanded(
                  child: _TabItem(
                    data: tabs[i],
                    selected: i == index,
                    badge: i < badges.length ? badges[i] : 0,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.data,
    required this.selected,
    required this.onTap,
    this.badge = 0,
  });

  final _TabData data;
  final bool selected;
  final VoidCallback onTap;

  /// عدد غير المقروء (0 = بلا شارة).
  final int badge;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 3,
            width: selected ? 26 : 0,
            decoration: BoxDecoration(
              color: AppColors.teal,
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: selected ? 1 : 0),
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOut,
              builder: (BuildContext context, double t, Widget? child) {
                final Color color =
                    Color.lerp(AppColors.textSecondary, AppColors.teal, t)!;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Stack(
                      clipBehavior: Clip.none,
                      children: <Widget>[
                        Icon(
                          selected ? data.activeIcon : data.icon,
                          size: 23,
                          color: color,
                        ),
                        if (badge > 0)
                          Positioned(
                            top: -5,
                            right: -8,
                            child: Container(
                              constraints: const BoxConstraints(minWidth: 16),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 1,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.error,
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: AppColors.surface,
                                  width: 1.4,
                                ),
                              ),
                              child: Text(
                                badge > 99 ? '99+' : '$badge',
                                textAlign: TextAlign.center,
                                style: text.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 10,
                                  height: 1.1,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      data.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelSmall?.copyWith(
                        color: color,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabData {
  const _TabData({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}
