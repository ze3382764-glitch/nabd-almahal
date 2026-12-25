// features/auth/presentation/login_screen.dart
import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/routing/app_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/brand_button.dart';
import '../../../core/widgets/brand_checkbox.dart';
import '../../../core/widgets/brand_snackbar.dart';
import '../../../core/widgets/brand_text_field.dart';
import '../data/repositories/auth_repository.dart';
import 'widgets/auth_header.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final AuthRepository _auth = AuthRepository();

  String? _usernameError;
  String? _passwordError;
  bool _rememberMe = true;
  bool _loading = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool _validate() {
    final String username = _usernameController.text.trim();
    final String password = _passwordController.text;

    String? usernameError;
    String? passwordError;

    if (username.isEmpty) {
      usernameError = 'أدخل اسم المستخدم';
    } else if (username.length < 3) {
      usernameError = 'اسم المستخدم قصير جدًا (3 أحرف على الأقل)';
    }

    if (password.isEmpty) {
      passwordError = 'أدخل كلمة المرور';
    } else if (password.length < 6) {
      passwordError = 'كلمة المرور لا تقل عن 6 أحرف';
    }

    setState(() {
      _usernameError = usernameError;
      _passwordError = passwordError;
    });

    return usernameError == null && passwordError == null;
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (_loading || !_validate()) return;

    setState(() => _loading = true);
    try {
      await _auth.login(
        username: _usernameController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;
      AppRouter.loggedIn = true;
      showBrandSnackBar(
        context,
        'تم تسجيل الدخول بنجاح. أهلًا بك في نبض المحل.',
        type: BrandSnackType.success,
      );
      AppRoutes.goHome(context);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _passwordError = error.message);
      showBrandSnackBar(context, error.message, type: BrandSnackType.error);
    } catch (_) {
      if (!mounted) return;
      showBrandSnackBar(
        context,
        'تعذّر الاتصال بالخادم. تحقّق من الإنترنت وحاول مجددًا.',
        type: BrandSnackType.error,
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _onForgotPassword() {
    showBrandSnackBar(
      context,
      'سنرسل رابط استعادة كلمة المرور إلى جهة الاتصال المرتبطة بحسابك.',
      type: BrandSnackType.info,
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AppBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.lg,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - AppSpacing.lg * 2,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      const AuthHeader(),
                      const SizedBox(height: AppSpacing.xl),
                      BrandTextField(
                        label: 'اسم المستخدم',
                        hint: 'zeina',
                        controller: _usernameController,
                        prefixIcon: Icons.person_outline_rounded,
                        errorText: _usernameError,
                        textInputAction: TextInputAction.next,
                        autofillHints: const <String>[AutofillHints.username],
                        onChanged: (_) {
                          if (_usernameError != null) {
                            setState(() => _usernameError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md + 4),
                      BrandTextField(
                        label: 'كلمة المرور',
                        hint: 'أدخل كلمة المرور',
                        controller: _passwordController,
                        obscure: true,
                        prefixIcon: Icons.lock_outline_rounded,
                        errorText: _passwordError,
                        textInputAction: TextInputAction.done,
                        autofillHints: const <String>[AutofillHints.password],
                        onSubmitted: (_) => _submit(),
                        onChanged: (_) {
                          if (_passwordError != null) {
                            setState(() => _passwordError = null);
                          }
                        },
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: BrandCheckbox(
                              value: _rememberMe,
                              onChanged: (bool value) =>
                                  setState(() => _rememberMe = value),
                              label: 'تذكّرني على هذا الجهاز',
                            ),
                          ),
                          TextButton(
                            onPressed: _onForgotPassword,
                            child: const Text('نسيت كلمة المرور؟'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      BrandButton(
                        label: 'تسجيل الدخول',
                        onPressed: _submit,
                        isLoading: _loading,
                      ),
                      const SizedBox(height: AppSpacing.md - 4),
                      BrandButton(
                        label: 'إنشاء حساب جديد',
                        variant: BrandButtonVariant.outlined,
                        onPressed: () => AppRoutes.goSignup(context),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'بدخولك أنت توافق على شروط الاستخدام وسياسة الخصوصية.',
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
