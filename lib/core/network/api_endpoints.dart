// core/network/api_endpoints.dart

class ApiEndpoints {
  const ApiEndpoints._();

  /// مضيف الخادم (قابل للتجاوز عبر --dart-define=API_HOST=…).
  static const String host = String.fromEnvironment(
    'API_HOST',
    defaultValue: '10.137.236.56',
  );

  /// المسار الأساسي لكل طلبات الـ API.
  static const String basePath = '/nabd_almhl/backend/api';

  /// العنوان الأساسي الكامل.
  static const String baseUrl = 'http://$host$basePath';

  // ── المصادقة ───────────────────────────────────────────────────────────────
  static const String signup = '/signup';
  static const String login = '/login';
  static const String logout = '/logout';

  // ── التصنيفات ──────────────────────────────────────────────────────────────
  static const String categories = '/categories';

  // ── المنتجات (UC-01) ───────────────────────────────────────────────────────
  /// `GET /products` (قائمة) و `POST /products` (إنشاء).
  static const String products = '/products';

  /// `PUT /products/{id}` و `DELETE /products/{id}`.
  static String product(String id) => '/products/$id';

  // ── المخزون (UC-02) ────────────────────────────────────────────────────────
  /// `POST /products/{id}/adjust_stock`.
  static String adjustStock(String id) => '/products/$id/adjust_stock';

  /// `GET /products/{id}/movements`.
  static String productMovements(String id) => '/products/$id/movements';

  // ── المبيعات ───────────────────────────────────────────────────────────────
  static const String saleCreate = '/sale_create';
  static const String salesList = '/sales_list';

  // ── لوحة التحكم ────────────────────────────────────────────────────────────
  static const String dashboard = '/dashboard';

  // ── المصروفات (UC-04) ──────────────────────────────────────────────────────
  static const String expensesSave = '/expenses_save';
  static const String expensesList = '/expenses';

  // ── التقارير (UC-04/UC-05) ─────────────────────────────────────────────────
  static const String reportsNetProfit = '/reports/net_profit';
  static const String reportsSalesByDay = '/reports/sales_by_day';
  static const String reportsTopProducts = '/reports/top_products';
  static const String reportsSummary = '/reports/summary';

  // ── التنبيهات (UC-06) ──────────────────────────────────────────────────────
  static const String alerts = '/alerts';
  static const String alertsScan = '/alerts/scan';
  static const String alertsCount = '/alerts/count';

  /// `POST /alerts/{id}/read`.
  static String alertRead(String id) => '/alerts/$id/read';

  // ── المستخدمون (UC-09) ─────────────────────────────────────────────────────
  /// `GET /users` (قائمة) و`POST /users` (إنشاء).
  static const String users = '/users';

  /// `GET /users/roles` (قائمة الأدوار).
  static const String usersRoles = '/users/roles';

  /// `GET /users/{id}` و`PUT /users/{id}` و`DELETE /users/{id}`.
  static String user(String id) => '/users/$id';

  /// `POST /users/{id}/activate`.
  static String userActivate(String id) => '/users/$id/activate';

  /// `POST /users/{id}/reset_password`.
  static String userResetPassword(String id) => '/users/$id/reset_password';
}
