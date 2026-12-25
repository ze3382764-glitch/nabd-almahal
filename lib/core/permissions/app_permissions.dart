// core/permissions/app_permissions.dart

import '../storage/app_prefs.dart';

/// الأدوار في المحل: التسمية العربية (للواجهة) والمفتاح الإنجليزي (للـ API).
class AppRoles {
  const AppRoles._();

  static const String owner = 'Owner';
  static const String cashier = 'Cashier';
  static const String inventoryManager = 'InventoryManager';
  static const String admin = 'Admin';

  /// أسماء الأدوار المعروضة في شاشة إنشاء الحساب.
  static const List<String> labels = <String>[
    'صاحب المحل',
    'موظف مبيعات',
    'مسؤول مخزون',
  ];

  /// يحوّل التسمية العربية (من الواجهة) إلى مفتاح الدور للـ API.
  static String toApi(String label) {
    switch (label) {
      case 'صاحب المحل':
        return owner;
      case 'موظف مبيعات':
        return cashier;
      case 'مسؤول مخزون':
        return inventoryManager;
      default:
        return label;
    }
  }

  /// يحوّل مفتاح الدور (من الـ API) إلى التسمية العربية.
  static String toLabel(String? role) {
    switch (role) {
      case owner:
        return 'صاحب المحل';
      case cashier:
        return 'موظف مبيعات';
      case inventoryManager:
        return 'مسؤول مخزون';
      case admin:
        return 'مدير النظام';
      default:
        return 'مستخدم';
    }
  }
}

/// الأفعال التي يمكن التحقّق من صلاحية تنفيذها داخل التطبيق.
///
/// تُستخدم لإظهار/إخفاء الأزرار والتبويبات، ولحماية المسارات.
enum AppAction {
  viewDashboard,
  viewSales,
  createSale,
  viewInventory,
  editProduct,
  adjustStock,
  viewExpenses,
  saveExpense,
  viewReports,
  viewAlerts,
  viewSettings,
  manageUsers,
}

/// مصفوفة الصلاحيات حسب الدور (RBAC).
///
/// الأدوار تأتي من الخادم بصيغة إنجليزية: Owner / Cashier / InventoryManager
/// (و Admin دعمًا إضافيًا).
class AppPermissions {
  const AppPermissions._();

  /// جميع الأفعال الممكنة (للمالك والمدير).
  static const Set<AppAction> _all = <AppAction>{
    AppAction.viewDashboard,
    AppAction.viewSales,
    AppAction.createSale,
    AppAction.viewInventory,
    AppAction.editProduct,
    AppAction.adjustStock,
    AppAction.viewExpenses,
    AppAction.saveExpense,
    AppAction.viewReports,
    AppAction.viewAlerts,
    AppAction.viewSettings,
    AppAction.manageUsers,
  };

  static const Map<String, Set<AppAction>> _matrix = <String, Set<AppAction>>{
    'Owner': _all,
    'Admin': _all,
    'Cashier': <AppAction>{
      AppAction.viewDashboard,
      AppAction.viewSales,
      AppAction.createSale,
      AppAction.viewInventory,
      AppAction.viewAlerts,
    },
    'InventoryManager': <AppAction>{
      AppAction.viewDashboard,
      AppAction.viewInventory,
      AppAction.editProduct,
      AppAction.adjustStock,
      AppAction.viewAlerts,
    },
  };

  /// هل يمتلك [role] صلاحية تنفيذ [action]؟
  static bool can(String? role, AppAction action) {
    if (role == null) return false;
    return _matrix[role]?.contains(action) ?? false;
  }

  /// هل يمتلك دور المستخدم الحالي صلاحية تنفيذ [action]؟
  static bool canCurrent(AppAction action) => can(AppPrefs.role, action);

  /// اختصار: هل يملك المستخدم الحالي صلاحية إدارة المستخدمين؟
  static bool get canManageUsers => canCurrent(AppAction.manageUsers);

  /// دور المستخدم الحالي (من الجلسة المحفوظة).
  static String? get currentRole => AppPrefs.role;

  /// كل أفعال الدور (فارغة إذا كان الدور غير معروف).
  static Set<AppAction> actionsFor(String? role) =>
      _matrix[role] ?? const <AppAction>{};

  /// الوصف العربي للدور (للعرض في الإعدادات).
  static String labelFor(String? role) => AppRoles.toLabel(role);
}
