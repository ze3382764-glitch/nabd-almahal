// features/auth/data/repositories/auth_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../../../../core/permissions/app_permissions.dart';
import '../../../../core/storage/app_prefs.dart';
import '../models/user_model.dart';

/// مستودع المصادقة: يتعامل مع الواجهة الخلفية (PHP + جلسة كوكي).
class AuthRepository {
  AuthRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  /// تسجيل الدخول: يبدأ جلسة PHP ويحفظ بيانات المستخدم محليًا.
  Future<UserModel> login({
    required String username,
    required String password,
  }) async {
    final dynamic data = await _client.post(
      ApiEndpoints.login,
      body: <String, dynamic>{
        'userName': username.trim(),
        'password': password,
      },
    );

    final UserModel user = UserModel.fromJson(asMap(data));
    await _persist(user);
    return user;
  }

  /// إنشاء حساب جديد (يبدأ الجلسة تلقائيًا في الخادم) ثم يحفظها محليًا.
  Future<UserModel> signup({
    required String fullName,
    required String shopName,
    required String username,
    required String password,
    required String role,
  }) async {
    // الدور المُرسل للتخزين: التسمية العربية أو المفتاح الإنجليزي كلاهما مقبول.
    final String apiRole = AppRoles.toApi(role);

    final dynamic data = await _client.post(
      ApiEndpoints.signup,
      body: <String, dynamic>{
        'fullName': fullName.trim(),
        'userName': username.trim(),
        'password': password,
        'role': apiRole,
        'shopName': shopName.trim(),
      },
    );

    final Map<String, dynamic> map = asMap(data);
    final UserModel user = UserModel(
      userId: asInt(pick(map, <String>['userId', 'id'])),
      fullName: fullName.trim(),
      userName: asString(pick(map, <String>['userName', 'username']),
          fallback: username.trim()),
      role: asString(pick(map, <String>['role']), fallback: apiRole),
      shopName: shopName.trim(),
    );
    await _persist(user);
    return user;
  }

  /// تسجيل الخروج: ينهي الجلسة على الخادم ويفرّغ كل شيء محليًا.
  Future<void> logout() async {
    try {
      await _client.post(ApiEndpoints.logout);
    } catch (_) {
      // نتجاهل أخطاء الخادم عند الخروج — الأهم تفريغ الجلسة محليًا.
    }
    await _client.resetSession();
    await AppPrefs.clearSession();
  }

  Future<void> _persist(UserModel user) {
    return AppPrefs.saveSession(
      userId: user.userId,
      userName: user.userName,
      fullName: user.fullName,
      role: user.role,
      shopName: user.shopName,
    );
  }
}
