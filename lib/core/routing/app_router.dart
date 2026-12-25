// core/routing/app_router.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/alerts/presentation/alerts_screen.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/signup_screen.dart';
import '../../features/expenses/presentation/expenses_screen.dart';
import '../../features/forbidden/presentation/forbidden_screen.dart';
import '../../features/inventory/data/models/product_model.dart';
import '../../features/inventory/presentation/product_form_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../../features/reports/presentation/reports_screen.dart';
import '../../features/sales/presentation/sale_form_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/users/data/models/user_admin_model.dart';
import '../../features/users/presentation/user_form_screen.dart';
import '../../features/users/presentation/users_screen.dart';
import '../../shell/main_shell.dart';
import '../constants/app_colors.dart';
import '../permissions/app_permissions.dart';
import '../storage/app_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/brand_logo.dart';

/// مسارات التطبيق المسمّاة.
class AppRoutes {
  const AppRoutes._();

  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String saleForm = '/sales/sale_form';
  static const String productForm = '/inventory/product_form';
  static const String expenses = '/expenses';
  static const String reports = '/reports';
  static const String alerts = '/alerts';
  static const String settings = '/settings';
  static const String users = '/users';
  static const String userForm = '/users/form';
  static const String forbidden = '/forbidden';

  static void goOnboarding(BuildContext context) => context.go(onboarding);
  static void goLogin(BuildContext context) => context.go(login);
  static void goSignup(BuildContext context) => context.go(signup);
  static void goHome(BuildContext context) => context.go(home);
  static void goSplash(BuildContext context) => context.go(splash);
  static void goForbidden(BuildContext context) => context.go(forbidden);

  // تُعيد نتيجة الدفع (true عند نجاح العملية) حتى تُحدّث القوائم المستدعية.
  static Future<Object?> goSaleForm(BuildContext context) =>
      context.push<Object?>(saleForm);

  /// يفتح نموذج المنتج: وضع الإنشاء بلا [product]، ووضع التعديل بتمريره.
  static Future<Object?> goProductForm(
    BuildContext context, {
    Product? product,
  }) =>
      context.push<Object?>(productForm, extra: product);

  static Future<Object?> goExpenses(BuildContext context) =>
      context.push<Object?>(expenses);
  static Future<Object?> goReports(BuildContext context) =>
      context.push<Object?>(reports);
  static Future<Object?> goAlerts(BuildContext context) =>
      context.push<Object?>(alerts);
  static Future<Object?> goSettings(BuildContext context) =>
      context.push<Object?>(settings);

  /// يفتح شاشة إدارة المستخدمين.
  static Future<Object?> goUsers(BuildContext context) =>
      context.push<Object?>(users);

  /// يفتح نموذج المستخدم: وضع الإنشاء بلا [user]، ووضع التعديل بتمريره.
  static Future<Object?> goUserForm(
    BuildContext context, {
    ManagedUser? user,
  }) =>
      context.push<Object?>(userForm, extra: user);
}

/// حالة جلسة التطبيق المشتركة، يقرأها الراوتر وحاجب الصلاحيات.
class AppRouter {
  const AppRouter._();

  /// علم الجلسة الحالي (يُضبط عند الدخول/الخروج، ويُدعَم بالتخزين المحلي).
  static bool loggedIn = false;

  /// هل المستخدم مُسجّل الدخول؟ (العلم الحيّ أو الجلسة المحفوظة).
  static bool get isAuthenticated => loggedIn || AppPrefs.isLoggedIn;
}

/// المسارات المحميّة (تتطلّب جلسة صالحة).
const Set<String> _protectedRoutes = <String>{
  AppRoutes.home,
  AppRoutes.saleForm,
  AppRoutes.productForm,
  AppRoutes.expenses,
  AppRoutes.reports,
  AppRoutes.alerts,
  AppRoutes.settings,
  AppRoutes.users,
  AppRoutes.userForm,
};

/// الصلاحية المطلوبة لكل مسار (حماية الأدوار).
const Map<String, AppAction> _routeActions = <String, AppAction>{
  AppRoutes.saleForm: AppAction.createSale,
  AppRoutes.productForm: AppAction.editProduct,
  AppRoutes.expenses: AppAction.viewExpenses,
  AppRoutes.reports: AppAction.viewReports,
  AppRoutes.alerts: AppAction.viewAlerts,
  AppRoutes.settings: AppAction.viewSettings,
  AppRoutes.users: AppAction.manageUsers,
  AppRoutes.userForm: AppAction.manageUsers,
};

String? _guard(BuildContext context, GoRouterState state) {
  final String location = state.matchedLocation;

  // شاشة الإقلاع تقرّر وجهتها بنفسها.
  if (location == AppRoutes.splash) return null;

  // مسارات عامّة لا تتطلّب جلسة.
  if (!_protectedRoutes.contains(location)) return null;

  // تتطلّب جلسة صالحة.
  if (!AppRouter.isAuthenticated) return AppRoutes.login;

  // حماية الأدوار (RBAC).
  final AppAction? action = _routeActions[location];
  if (action != null && !AppPermissions.canCurrent(action)) {
    return AppRoutes.forbidden;
  }
  return null;
}

/// انتقال موحّد: تلاشٍ خفيف مع انزلاق لطيف من الأسفل.
CustomTransitionPage<void> _page(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    transitionsBuilder: (BuildContext context, Animation<double> animation,
        Animation<double> secondary, Widget child) {
      final CurvedAnimation curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.05),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// الراوتر المركزي لتطبيق "نبض المحل".
final GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.splash,
  redirect: _guard,
  routes: <RouteBase>[
    GoRoute(
      path: AppRoutes.splash,
      builder: (BuildContext context, GoRouterState state) =>
          const SplashScreen(),
    ),
    GoRoute(
      path: AppRoutes.onboarding,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const OnboardingScreen()),
    ),
    GoRoute(
      path: AppRoutes.login,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const LoginScreen()),
    ),
    GoRoute(
      path: AppRoutes.signup,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const SignupScreen()),
    ),
    GoRoute(
      path: AppRoutes.home,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const MainShell()),
    ),
    GoRoute(
      path: AppRoutes.saleForm,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const SaleFormScreen()),
    ),
    GoRoute(
      path: AppRoutes.productForm,
      pageBuilder: (BuildContext context, GoRouterState state) => _page(
        state,
        ProductFormScreen(
          initialProduct: state.extra is Product ? state.extra! as Product : null,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.expenses,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const ExpensesScreen()),
    ),
    GoRoute(
      path: AppRoutes.reports,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const ReportsScreen()),
    ),
    GoRoute(
      path: AppRoutes.alerts,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const AlertsScreen()),
    ),
    GoRoute(
      path: AppRoutes.settings,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const SettingsScreen()),
    ),
    GoRoute(
      path: AppRoutes.users,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const UsersScreen()),
    ),
    GoRoute(
      path: AppRoutes.userForm,
      pageBuilder: (BuildContext context, GoRouterState state) => _page(
        state,
        UserFormScreen(
          initialUser: state.extra is ManagedUser
              ? state.extra! as ManagedUser
              : null,
        ),
      ),
    ),
    GoRoute(
      path: AppRoutes.forbidden,
      pageBuilder: (BuildContext context, GoRouterState state) =>
          _page(state, const ForbiddenScreen()),
    ),
  ],
  errorBuilder: (BuildContext context, GoRouterState state) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            'تعذّر الوصول إلى هذه الشاشة.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
      ),
    );
  },
);

/// شاشة الإقلاع: هوية العلامة ثم توجيه حسب وجود الجلسة (بلا شاشة ترحيب).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _decide();
  }

  Future<void> _decide() async {
    // مهلة قصيرة لإظهار هوية التطبيق بسلاسة.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    if (!mounted) return;

    if (AppPrefs.isLoggedIn) {
      AppRouter.loggedIn = true;
      AppRoutes.goHome(context);
    } else {
      AppRoutes.goLogin(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.86, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutBack,
          builder: (BuildContext context, double value, Widget? child) {
            return Opacity(
              opacity: value.clamp(0.0, 1.0),
              child: Transform.scale(scale: value, child: child),
            );
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const BrandLogoMark(
                size: 88,
                background: Colors.white,
                pulseColor: AppColors.teal,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                'نبض المحل',
                style: text.headlineLarge?.copyWith(
                  color: AppColors.textOnDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs + 2),
              Text(
                'إدارة ذكية لمحلك',
                style: text.bodyMedium?.copyWith(
                  color: AppColors.textOnDark.withValues(alpha: 0.7),
                ),
              ),
              const SizedBox(height: AppSpacing.xl + 8),
              const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.4,
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.teal),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
