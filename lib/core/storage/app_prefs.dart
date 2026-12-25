// core/storage/app_prefs.dart
import 'package:shared_preferences/shared_preferences.dart';

/// مفاتيح التخزين المحلي للجلسة.
class AppPrefsKeys {
  const AppPrefsKeys._();

  static const String loggedIn = 'logged_in';
  static const String userId = 'user_id';
  static const String userName = 'user_name';
  static const String fullName = 'full_name';
  static const String role = 'role';
  static const String shopName = 'shop_name';
}

/// تخزين محلي لجلسة المستخدم.
///
/// المصادقة تعتمد على كوكي جلسة PHP (PHPSESSID) يُحفظ في `ApiClient`،
/// أمّا هذا الصنف فيحفظ بيانات العرض والأعلام (هل سجّل الدخول؟ ما دوره؟)
/// ليتّخذ راوتر التطبيق قراره عند الإقلاع دون انتظار الشبكة.
class AppPrefs {
  AppPrefs._();

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// هل يوجد جلسة محفوظة؟
  static bool get isLoggedIn => _prefs?.getBool(AppPrefsKeys.loggedIn) ?? false;

  static int? get userId => _prefs?.getInt(AppPrefsKeys.userId);
  static String? get userName => _prefs?.getString(AppPrefsKeys.userName);
  static String? get fullName => _prefs?.getString(AppPrefsKeys.fullName);
  static String? get role => _prefs?.getString(AppPrefsKeys.role);
  static String? get shopName => _prefs?.getString(AppPrefsKeys.shopName);

  /// يحفظ بيانات الجلسة كاملة بعد نجاح تسجيل الدخول أو إنشاء الحساب.
  static Future<void> saveSession({
    required int? userId,
    required String userName,
    required String fullName,
    required String role,
    required String shopName,
  }) async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;

    await prefs.setBool(AppPrefsKeys.loggedIn, true);
    if (userId != null) {
      await prefs.setInt(AppPrefsKeys.userId, userId);
    }
    await prefs.setString(AppPrefsKeys.userName, userName);
    await prefs.setString(AppPrefsKeys.fullName, fullName);
    await prefs.setString(AppPrefsKeys.role, role);
    await prefs.setString(AppPrefsKeys.shopName, shopName);
  }

  /// يمسح الجلسة المحلية (عند تسجيل الخروج أو استجابة 401).
  static Future<void> clearSession() async {
    final SharedPreferences? prefs = _prefs;
    if (prefs == null) return;

    await prefs.remove(AppPrefsKeys.loggedIn);
    await prefs.remove(AppPrefsKeys.userId);
    await prefs.remove(AppPrefsKeys.userName);
    await prefs.remove(AppPrefsKeys.fullName);
    await prefs.remove(AppPrefsKeys.role);
    await prefs.remove(AppPrefsKeys.shopName);
  }
}
