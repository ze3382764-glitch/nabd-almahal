// features/users/presentation/user_form_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../data/models/user_admin_model.dart';
import '../data/repositories/users_repository.dart';

/// شاشة إنشاء/تعديل مستخدم (UC-09).
///
/// • وضع الإنشاء: بلا [initialUser] → `POST /users` (مع كلمة المرور).
/// • وضع التعديل: بتمرير [initialUser] → `PUT /users/{id}` (بلا كلمة المرور).
class UserFormScreen extends StatefulWidget {
  const UserFormScreen({super.key, this.initialUser});

  /// المستخدم المُراد تعديله؛ `null` يعني وضع الإنشاء.
  final ManagedUser? initialUser;

  @override
  State<UserFormScreen> createState() => _UserFormScreenState();
}

class _UserFormScreenState extends State<UserFormScreen> {
  /// أدوار احتياطية عند تعذّر جلب الأدوار من الخادم.
  static const List<String> _fallbackRoles = <String>[
    'Owner',
    'Cashier',
    'InventoryManager',
    'Admin',
  ];

  final UsersRepository _repository = UsersApiRepository();

  late final TextEditingController _fullNameController;
  late final TextEditingController _userNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _shopNameController;
  final TextEditingController _passwordController = TextEditingController();

  List<String> _roles = _fallbackRoles;
  String _selectedRole = _fallbackRoles.first;

  String? _fullNameError;
  String? _userNameError;
  String? _emailError;
  String? _passwordError;
  bool _saving = false;

  bool get _isEdit => widget.initialUser != null;

  @override
  void initState() {
    super.initState();
    final ManagedUser? u = widget.initialUser;

    _fullNameController = TextEditingController(text: u?.fullName ?? '');
    _userNameController = TextEditingController(text: u?.userName ?? '');
    _emailController = TextEditingController(text: u?.email ?? '');
    _phoneController = TextEditingController(text: u?.phone ?? '');
    _shopNameController = TextEditingController(text: u?.shopName ?? '');

    if (u != null && u.roleName.isNotEmpty) {
      _selectedRole = u.roleName;
    }

    _loadRoles();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _userNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _shopNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadRoles() async {
    List<String> names = const <String>[];
    try {
      final List<RoleOption> options = await _repository.fetchRoles();
      names = options
          .map((RoleOption o) => o.name)
          .where((String n) => n.isNotEmpty)
          .toList(growable: true);
    } on ApiException {
      names = const <String>[];
    }
    if (!mounted) return;

    // احتياط: الأدوار المعروفة عند غياب بيانات الخادم.
    if (names.isEmpty) names = List<String>.of(_fallbackRoles);

    // ضمان ظهور دور المستخدم الحالي حتى لو غاب من القائمة.
    final String current = widget.initialUser?.roleName ?? '';
    if (current.isNotEmpty && !names.contains(current)) {
      names = <String>[current, ...names];
    }

    setState(() {
      _roles = names;
      if (!_roles.contains(_selectedRole)) _selectedRole = _roles.first;
    });
  }

  bool _validate() {
    final String? fullNameError =
        Validators.requiredField(_fullNameController.text, field: 'الاسم الكامل');
    final String? userNameError = Validators.validUsername(_userNameController.text);
    final String? emailError = Validators.validOptionalEmail(_emailController.text);
    final String? passwordError =
        _isEdit ? null : Validators.validPassword(_passwordController.text);

    setState(() {
      _fullNameError = fullNameError;
      _userNameError = userNameError;
      _emailError = emailError;
      _passwordError = passwordError;
    });

    return fullNameError == null &&
        userNameError == null &&
        emailError == null &&
        passwordError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_saving) return;
    if (!_validate()) return;

    setState(() => _saving = true);
    try {
      if (_isEdit) {
        await _repository.updateUser(
          widget.initialUser!.id,
          UpdateUserDraft(
            fullName: _fullNameController.text.trim(),
            userName: _userNameController.text.trim(),
            role: _selectedRole,
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            shopName: _shopNameController.text.trim(),
          ),
        );
      } else {
        await _repository.createUser(
          CreateUserDraft(
            fullName: _fullNameController.text.trim(),
            userName: _userNameController.text.trim(),
            password: _passwordController.text,
            role: _selectedRole,
            email: _emailController.text.trim(),
            phone: _phoneController.text.trim(),
            shopName: _shopNameController.text.trim(),
          ),
        );
      }
      if (!mounted) return;
      showBrandSnackBar(
        context,
        _isEdit ? 'تم تحديث بيانات المستخدم بنجاح' : 'تم إنشاء المستخدم بنجاح',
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
                label: 'الاسم الكامل',
                hint: 'مثال: أحمد محمد الفيتوري',
                controller: _fullNameController,
                prefixIcon: Icons.person_outline_rounded,
                errorText: _fullNameError,
                required: true,
                textCapitalization: TextCapitalization.words,
                onChanged: (_) {
                  if (_fullNameError != null) setState(() => _fullNameError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'اسم المستخدم',
                hint: 'مثال: ahmed',
                controller: _userNameController,
                prefixIcon: Icons.alternate_email_rounded,
                errorText: _userNameError,
                required: true,
                onChanged: (_) {
                  if (_userNameError != null) setState(() => _userNameError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              _RoleDropdown(
                roles: _roles,
                value: _selectedRole,
                onChanged: (String value) => setState(() => _selectedRole = value),
              ),
              const SizedBox(height: AppSpacing.md + 4),
              if (!_isEdit) ...<Widget>[
                BrandTextField(
                  label: 'كلمة المرور',
                  hint: '6 أحرف على الأقل',
                  controller: _passwordController,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscure: true,
                  errorText: _passwordError,
                  required: true,
                  onChanged: (_) {
                    if (_passwordError != null) {
                      setState(() => _passwordError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md + 4),
              ],
              BrandTextField(
                label: 'البريد الإلكتروني (اختياري)',
                hint: 'name@example.com',
                controller: _emailController,
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
                errorText: _emailError,
                onChanged: (_) {
                  if (_emailError != null) setState(() => _emailError = null);
                },
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'الهاتف (اختياري)',
                hint: 'مثال: 0912345678',
                controller: _phoneController,
                prefixIcon: Icons.phone_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: AppSpacing.md + 4),
              BrandTextField(
                label: 'المحل (اختياري)',
                hint: 'مثال: بقالة الأمانة',
                controller: _shopNameController,
                prefixIcon: Icons.storefront_outlined,
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: AppSpacing.xl),
              BrandButton(
                label: _isEdit ? 'حفظ التعديلات' : 'إنشاء المستخدم',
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
          _isEdit ? 'تعديل المستخدم' : 'مستخدم جديد',
          style: text.headlineMedium?.copyWith(
            color: AppColors.navy,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _isEdit
              ? 'عدّل بيانات المستخدم ودوره (كلمة المرور تُعاد من شاشة المستخدمين)'
              : 'أدخل بيانات المستخدم لإنشاء حسابه',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

/// قائمة منسدلة لاختيار دور المستخدم (بعرض عربي وقيمة إنجليزية).
class _RoleDropdown extends StatelessWidget {
  const _RoleDropdown({
    required this.roles,
    required this.value,
    required this.onChanged,
  });

  final List<String> roles;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          'الدور',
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
            child: DropdownButton<String>(
              value: value,
              isExpanded: true,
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
              items: <DropdownMenuItem<String>>[
                for (final String role in roles)
                  DropdownMenuItem<String>(
                    value: role,
                    child: Text(AppRoles.toLabel(role)),
                  ),
              ],
              onChanged: (String? selected) {
                if (selected != null) onChanged(selected);
              },
            ),
          ),
        ),
      ],
    );
  }
}
