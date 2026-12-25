// features/auth/presentation/signup_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_checkbox.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../../../core/widgets/password_strength_bar.dart';
import '../data/repositories/auth_repository.dart';
import 'widgets/auth_header.dart';
import 'widgets/role_selector.dart';

/// شاشة إنشاء حساب جديد.
///
/// تجمع بيانات المالك والمحل والدور، مع تحقّق فوري بالعربية، مؤشّر قوة
/// كلمة مرور مخصّص، وحالة تحميل على الزر بلا أي قفزة في التنسيق.
class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();

  final AuthRepository _auth = AuthRepository();

  String _role = AppRoles.labels.first;

  String? _fullNameError;
  String? _shopNameError;
  String? _usernameError;
  String? _passwordError;
  String? _confirmError;
  bool _termsError = false;

  bool _termsAccepted = false;
  bool _loading = false;
  PasswordStrength _strength = PasswordStrength.empty;

  @override
  void dispose() {
    _fullNameController.dispose();
    _shopNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  bool _validate() {
    final String fullName = _fullNameController.text.trim();
    final String shopName = _shopNameController.text.trim();
    final String username = _usernameController.text.trim();
    final String password = _passwordController.text;
    final String confirm = _confirmController.text;

    String? fullNameError;
    String? shopNameError;
    String? usernameError;
    String? passwordError;
    String? confirmError;

    if (fullName.isEmpty) {
      fullNameError = 'أدخل الاسم الكامل';
    } else if (fullName.length < 3) {
      fullNameError = 'الاسم قصير جدًا';
    }

    if (shopName.isEmpty) {
      shopNameError = 'أدخل اسم المحل';
    } else if (shopName.length < 2) {
      shopNameError = 'اسم المحل قصير جدًا';
    }

    if (username.isEmpty) {
      usernameError = 'أدخل اسم المستخدم';
    } else if (username.length < 3) {
      usernameError = 'اسم المستخدم لا يقل عن 3 أحرف';
    } else if (username.contains(' ')) {
      usernameError = 'اسم المستخدم لا يحتوي على مسافات';
    }

    if (password.isEmpty) {
      passwordError = 'أدخل كلمة المرور';
    } else if (password.length < 6) {
      passwordError = 'كلمة المرور لا تقل عن 6 أحرف';
    }

    if (confirm.isEmpty) {
      confirmError = 'أعد كتابة كلمة المرور';
    } else if (confirm != password) {
      confirmError = 'كلمتا المرور غير متطابقتين';
    }

    setState(() {
      _fullNameError = fullNameError;
      _shopNameError = shopNameError;
      _usernameError = usernameError;
      _passwordError = passwordError;
      _confirmError = confirmError;
      _termsError = !_termsAccepted;
    });

    return fullNameError == null &&
        shopNameError == null &&
        usernameError == null &&
        passwordError == null &&
        confirmError == null &&
        _termsAccepted;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !_validate()) return;

    setState(() => _loading = true);
    try {
      await _auth.signup(
        fullName: _fullNameController.text.trim(),
        shopName: _shopNameController.text.trim(),
        username: _usernameController.text.trim(),
        password: _passwordController.text,
        role: _role,
      );
      if (!mounted) return;
      showBrandSnackBar(
        context,
        'تم إنشاء حساب محلّك بنجاح. مرحبًا بك!',
        type: BrandSnackType.success,
      );
      AppRouter.loggedIn = true;
      AppRoutes.goHome(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _usernameError = error.message);
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } catch (_) {
      if (!mounted) return;
      showBrandSnackBar(
        context,
        'تعذّر إنشاء الحساب حاليًا. حاول مرة أخرى بعد قليل.',
        type: BrandSnackType.error,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.xl,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: IconButton(
                    onPressed: () => AppRoutes.goLogin(context),
                    icon: const Icon(Icons.arrow_forward_rounded),
                    color: AppColors.navy,
                    tooltip: 'رجوع',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const AuthHeader(
                  title: 'أنشئ حساب محلّك',
                  tagline: 'خطوة واحدة وتبدأ إدارة مبيعاتك بذكاء',
                ),
                const SizedBox(height: AppSpacing.xl),
                BrandTextField(
                  label: 'الاسم الكامل',
                  hint: 'أماني عبد الناصر',
                  controller: _fullNameController,
                  prefixIcon: Icons.person_outline_rounded,
                  errorText: _fullNameError,
                  required: true,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_fullNameError != null) {
                      setState(() => _fullNameError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'اسم المحل',
                  hint: 'مثال: بقالة النور',
                  controller: _shopNameController,
                  prefixIcon: Icons.storefront_outlined,
                  errorText: _shopNameError,
                  required: true,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) {
                    if (_shopNameError != null) {
                      setState(() => _shopNameError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'اسم المستخدم',
                  hint: 'amany ',
                  controller: _usernameController,
                  prefixIcon: Icons.alternate_email_rounded,
                  errorText: _usernameError,
                  required: true,
                  onChanged: (_) {
                    if (_usernameError != null) {
                      setState(() => _usernameError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md + 4),
                RoleSelector(
                  value: _role,
                  onChanged: (String value) => setState(() => _role = value),
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'كلمة المرور',
                  hint: '6 أحرف على الأقل',
                  controller: _passwordController,
                  obscure: true,
                  prefixIcon: Icons.lock_outline_rounded,
                  errorText: _passwordError,
                  required: true,
                  onChanged: (String value) {
                    setState(() {
                      _strength = PasswordStrengthBar.evaluate(value);
                      if (_passwordError != null) _passwordError = null;
                      if (_confirmError != null) _confirmError = null;
                    });
                  },
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: _strength == PasswordStrength.empty
                      ? const SizedBox(width: double.infinity)
                      : Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm + 2),
                          child: PasswordStrengthBar(strength: _strength),
                        ),
                ),
                const SizedBox(height: AppSpacing.md + 4),
                BrandTextField(
                  label: 'تأكيد كلمة المرور',
                  hint: 'أعد كتابة كلمة المرور',
                  controller: _confirmController,
                  obscure: true,
                  prefixIcon: Icons.lock_reset_rounded,
                  errorText: _confirmError,
                  required: true,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_confirmError != null) {
                      setState(() => _confirmError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.lg),
                BrandCheckbox(
                  value: _termsAccepted,
                  hasError: _termsError,
                  onChanged: (bool value) => setState(() {
                    _termsAccepted = value;
                    if (value) _termsError = false;
                  }),
                  label:
                      'أوافق على شروط الاستخدام وسياسة الخصوصية الخاصة بنبض المحل.',
                ),
                if (_termsError)
                  Padding(
                    padding: const EdgeInsets.only(top: 6, right: 32),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 15,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'يجب الموافقة على الشروط للمتابعة',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                color: AppColors.error,
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                BrandButton(
                  label: 'إنشاء الحساب',
                  onPressed: _submit,
                  isLoading: _loading,
                ),
                const SizedBox(height: AppSpacing.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Text(
                      'لديك حساب بالفعل؟',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    TextButton(
                      onPressed: _loading
                          ? null
                          : () => AppRoutes.goLogin(context),
                      child: const Text('تسجيل الدخول'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
