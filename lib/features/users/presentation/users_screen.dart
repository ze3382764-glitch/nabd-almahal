// features/users/presentation/users_screen.dart
import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/loading_shimmer.dart';
import '../../forbidden/presentation/forbidden_screen.dart';
import '../data/models/user_admin_model.dart';
import '../data/repositories/users_repository.dart';

/// شاشة إدارة المستخدمين (UC-09): عرض، بحث، فلترة، إنشاء، تعديل،
/// إيقاف/تفعيل، وإعادة تعيين كلمة المرور. متاحة لدورَي Owner و Admin.
class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  final UsersRepository _repository = UsersApiRepository();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  List<ManagedUser> _users = const <ManagedUser>[];
  bool _loading = true;
  String? _error;

  /// فلتر الحالة: `null` = الكل، `true` = نشط، `false` = موقوف.
  bool? _activeFilter;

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

  /// بحث بعد مهلة 300ms لتقليل الطلبات.
  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _load);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final List<ManagedUser> users = await _repository.fetchUsers(
        search: _searchController.text,
        isActive: _activeFilter,
      );
      if (!mounted) return;
      setState(() {
        _users = users;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    }
  }

  void _setFilter(bool? value) {
    if (_activeFilter == value) return;
    setState(() => _activeFilter = value);
    _load();
  }

  Future<void> _openForm(ManagedUser? user) async {
    final Object? result = await AppRoutes.goUserForm(context, user: user);
    if (result == true && mounted) _load();
  }

  Future<void> _confirmToggle(ManagedUser user) async {
    final bool activate = !user.isActive;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        final TextTheme text = Theme.of(dialogContext).textTheme;
        return AlertDialog(
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          ),
          title: Text(
            activate ? 'تفعيل المستخدم' : 'إيقاف المستخدم',
            style: text.titleMedium?.copyWith(
              color: AppColors.navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            activate
                ? 'هل تريد إعادة تفعيل حساب «${user.fullName}»؟'
                : 'هل تريد إيقاف حساب «${user.fullName}»؟ لن يستطيع الدخول بعد ذلك.',
            style: text.bodyMedium,
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('إلغاء'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: TextButton.styleFrom(
                foregroundColor: activate ? AppColors.tealDark : AppColors.error,
              ),
              child: Text(activate ? 'تفعيل' : 'إيقاف'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      if (activate) {
        await _repository.activateUser(user.id);
      } else {
        await _repository.deactivateUser(user.id);
      }
      if (!mounted) return;
      showBrandSnackBar(
        context,
        activate ? 'تم تفعيل المستخدم' : 'تم إيقاف المستخدم',
        type: BrandSnackType.success,
      );
      _load();
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    }
  }

  Future<void> _resetPassword(ManagedUser user) async {
    final TextEditingController controller = TextEditingController();
    String? errorText;

    final String? newPassword = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setStateDialog) {
            final TextTheme text = Theme.of(context).textTheme;
            return AlertDialog(
              backgroundColor: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              ),
              title: Text(
                'إعادة تعيين كلمة المرور',
                style: text.titleMedium?.copyWith(
                  color: AppColors.navy,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('كلمة مرور جديدة للمستخدم «${user.fullName}».', style: text.bodySmall),
                  const SizedBox(height: AppSpacing.md),
                  BrandTextField(
                    label: 'كلمة المرور الجديدة',
                    hint: '6 أحرف على الأقل',
                    controller: controller,
                    obscure: true,
                    errorText: errorText,
                  ),
                ],
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('إلغاء'),
                ),
                TextButton(
                  onPressed: () {
                    final String validation = Validators.validPassword(controller.text) ?? '';
                    if (validation.isNotEmpty) {
                      setStateDialog(() => errorText = validation);
                      return;
                    }
                    Navigator.of(dialogContext).pop(controller.text);
                  },
                  child: const Text('حفظ'),
                ),
              ],
            );
          },
        );
      },
    );

    controller.dispose();

    if (newPassword == null || !mounted) return;

    try {
      await _repository.resetPassword(user.id, newPassword);
      if (!mounted) return;
      showBrandSnackBar(context, 'تم إعادة تعيين كلمة المرور', type: BrandSnackType.success);
    } on ApiException catch (error) {
      if (!mounted) return;
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    }
  }

  void _openDetails(ManagedUser user) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSpacing.radiusLg),
        ),
      ),
      builder: (BuildContext sheetContext) {
        return _UserDetailsSheet(
          user: user,
          onEdit: () {
            Navigator.of(sheetContext).pop();
            _openForm(user);
          },
          onResetPassword: () {
            Navigator.of(sheetContext).pop();
            _resetPassword(user);
          },
          onToggleActive: () {
            Navigator.of(sheetContext).pop();
            _confirmToggle(user);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AppPermissions.canCurrent(AppAction.manageUsers)) {
      return const ForbiddenScreen();
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _buildHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: BrandTextField(
                label: 'بحث',
                hint: 'ابحث بالاسم أو اسم المستخدم أو البريد',
                controller: _searchController,
                prefixIcon: Icons.search_rounded,
                compact: true,
                onChanged: _onSearchChanged,
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            _buildFilters(),
            const SizedBox(height: AppSpacing.sm),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final TextTheme text = Theme.of(context).textTheme;
    final bool canPop = Navigator.of(context).canPop();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          if (canPop)
            IconButton(
              onPressed: () => Navigator.of(context).maybePop(),
              icon: const Icon(Icons.arrow_forward_rounded),
              color: AppColors.navy,
              tooltip: 'رجوع',
            ),
          Expanded(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(start: AppSpacing.xs),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'إدارة المستخدمين',
                    style: text.headlineSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text('حسابات المحل وأدوارها', style: text.bodySmall),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: () => _openForm(null),
            icon: const Icon(Icons.add_rounded),
            color: AppColors.tealDark,
            tooltip: 'مستخدم جديد',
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
          _FilterChip(
            label: 'الكل',
            selected: _activeFilter == null,
            onTap: () => _setFilter(null),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: 'نشط',
            selected: _activeFilter == true,
            onTap: () => _setFilter(true),
          ),
          const SizedBox(width: AppSpacing.sm),
          _FilterChip(
            label: 'موقوف',
            selected: _activeFilter == false,
            onTap: () => _setFilter(false),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const LoadingShimmer(showHeader: false, itemCount: 6);
    }

    if (_error != null) {
      return ErrorState(message: _error!, onRetry: _load);
    }

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.teal,
      child: _users.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: <Widget>[
                SizedBox(height: MediaQuery.of(context).size.height * 0.18),
                EmptyState(
                  icon: Icons.people_alt_outlined,
                  title: 'لا يوجد مستخدمون',
                  message: _searchController.text.isEmpty
                      ? 'ابدأ بإضافة مستخدم جديد للمحل'
                      : 'لا توجد نتائج مطابقة لبحثك',
                  actionLabel: 'مستخدم جديد',
                  onAction: () => _openForm(null),
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.xl,
              ),
              itemCount: _users.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacing.sm + 4),
              itemBuilder: (BuildContext context, int index) {
                final ManagedUser user = _users[index];
                return _UserTile(
                  user: user,
                  onTap: () => _openDetails(user),
                  onEdit: () => _openForm(user),
                  onResetPassword: () => _resetPassword(user),
                  onToggleActive: () => _confirmToggle(user),
                );
              },
            ),
    );
  }
}

/// شريحة فلتر موحّدة بهوية العلامة.
class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 1,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.teal : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 4),
          border: Border.all(
            color: selected ? AppColors.teal : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: text.labelMedium?.copyWith(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// عنصر مستخدم واحد مع قائمة إجراءات.
class _UserTile extends StatelessWidget {
  const _UserTile({
    required this.user,
    required this.onTap,
    required this.onEdit,
    required this.onResetPassword,
    required this.onToggleActive,
  });

  final ManagedUser user;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onResetPassword;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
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
              width: 46,
              height: 46,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppColors.navy,
                shape: BoxShape.circle,
              ),
              child: Text(
                user.initials,
                style: text.titleSmall?.copyWith(
                  color: AppColors.textOnDark,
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
                    user.fullName.isEmpty ? 'مستخدم' : user.fullName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(
                      color: AppColors.navy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${user.userName} · ${AppRoles.toLabel(user.roleName)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            _StatusChip(isActive: user.isActive),
            PopupMenuButton<String>(
              icon: const Icon(
                Icons.more_vert_rounded,
                color: AppColors.textMuted,
                size: 20,
              ),
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm + 4),
              ),
              onSelected: (String value) {
                switch (value) {
                  case 'edit':
                    onEdit();
                    break;
                  case 'reset':
                    onResetPassword();
                    break;
                  case 'toggle':
                    onToggleActive();
                    break;
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'edit',
                  child: Text('تعديل'),
                ),
                const PopupMenuItem<String>(
                  value: 'reset',
                  child: Text('إعادة تعيين كلمة المرور'),
                ),
                PopupMenuItem<String>(
                  value: 'toggle',
                  child: Text(user.isActive ? 'إيقاف' : 'تفعيل'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// شريحة حالة المستخدم (نشط/موقوف).
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final Color color = isActive ? AppColors.success : AppColors.error;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: Text(
        isActive ? 'نشط' : 'موقوف',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// الورقة السفلية لتفاصيل المستخدم وإجراءاته.
class _UserDetailsSheet extends StatelessWidget {
  const _UserDetailsSheet({
    required this.user,
    required this.onEdit,
    required this.onResetPassword,
    required this.onToggleActive,
  });

  final ManagedUser user;
  final VoidCallback onEdit;
  final VoidCallback onResetPassword;
  final VoidCallback onToggleActive;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: <Widget>[
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.navy,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    user.initials,
                    style: text.titleMedium?.copyWith(
                      color: AppColors.textOnDark,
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
                        user.fullName.isEmpty ? 'مستخدم' : user.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          color: AppColors.navy,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text('@${user.userName}', style: text.bodySmall),
                    ],
                  ),
                ),
                _StatusChip(isActive: user.isActive),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: AppSpacing.md),
            _InfoRow(
              icon: Icons.badge_outlined,
              label: 'الدور',
              value: AppRoles.toLabel(user.roleName),
            ),
            _InfoRow(
              icon: Icons.mail_outline_rounded,
              label: 'البريد',
              value: user.email.isEmpty ? '—' : user.email,
            ),
            _InfoRow(
              icon: Icons.phone_outlined,
              label: 'الهاتف',
              value: user.phone.isEmpty ? '—' : user.phone,
            ),
            _InfoRow(
              icon: Icons.storefront_outlined,
              label: 'المحل',
              value: user.shopName.isEmpty ? '—' : user.shopName,
            ),
            _InfoRow(
              icon: Icons.login_rounded,
              label: 'آخر دخول',
              value: user.lastLoginAt == null
                  ? 'لم يسجّل بعد'
                  : formatDate(user.lastLoginAt!),
            ),
            _InfoRow(
              icon: Icons.event_outlined,
              label: 'تاريخ الإنشاء',
              value: user.createdAt == null ? '—' : formatDate(user.createdAt!),
            ),
            const SizedBox(height: AppSpacing.lg),
            BrandButton(
              label: 'تعديل',
              icon: Icons.edit_outlined,
              variant: BrandButtonVariant.primary,
              onPressed: onEdit,
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            BrandButton(
              label: 'إعادة تعيين كلمة المرور',
              icon: Icons.lock_reset_rounded,
              variant: BrandButtonVariant.outlined,
              onPressed: onResetPassword,
            ),
            const SizedBox(height: AppSpacing.sm + 4),
            BrandButton(
              label: user.isActive ? 'إيقاف المستخدم' : 'تفعيل المستخدم',
              icon: user.isActive
                  ? Icons.block_rounded
                  : Icons.check_circle_outline_rounded,
              variant: BrandButtonVariant.ghost,
              onPressed: onToggleActive,
            ),
          ],
        ),
      ),
    );
  }
}

/// صف معلومة داخل الورقة السفلية.
class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm - 2),
      child: Row(
        children: <Widget>[
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.sm + 2),
          Text(label, style: text.bodySmall),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.end,
              style: text.titleSmall?.copyWith(
                color: AppColors.navy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
