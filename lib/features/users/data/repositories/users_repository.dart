// features/users/data/repositories/users_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/user_admin_model.dart';

/// واجهة مستودع إدارة المستخدمين (UC-09).
abstract class UsersRepository {
  /// جلب المستخدمين مع فلاتر اختيارية.
  Future<List<ManagedUser>> fetchUsers({
    String? role,
    bool? isActive,
    String? search,
    int limit = 100,
  });

  /// جلب مستخدم واحد بمعرّفه.
  Future<ManagedUser> fetchUser(String id);

  /// إنشاء مستخدم جديد، ويُعيد معرّفه كنص.
  Future<String> createUser(CreateUserDraft draft);

  /// تحديث بيانات مستخدم (بلا كلمة المرور).
  Future<void> updateUser(String id, UpdateUserDraft draft);

  /// إيقاف مستخدم (حذف منطقي).
  Future<void> deactivateUser(String id);

  /// إعادة تفعيل مستخدم موقوف.
  Future<void> activateUser(String id);

  /// إعادة تعيين كلمة مرور مستخدم.
  Future<void> resetPassword(String id, String newPassword);

  /// جلب قائمة الأدوار المتاحة.
  Future<List<RoleOption>> fetchRoles();
}

/// مستودع حقيقي يقرأ ويكتب عبر واجهة PHP: `users`.
class UsersApiRepository implements UsersRepository {
  UsersApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<List<ManagedUser>> fetchUsers({
    String? role,
    bool? isActive,
    String? search,
    int limit = 100,
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{'limit': limit};

    final String roleTerm = role?.trim() ?? '';
    if (roleTerm.isNotEmpty) query['role'] = roleTerm;

    if (isActive != null) query['isActive'] = isActive ? 1 : 0;

    final String searchTerm = search?.trim() ?? '';
    if (searchTerm.isNotEmpty) query['search'] = searchTerm;

    final dynamic data = await _client.get(ApiEndpoints.users, query: query);
    return asList(data)
        .map((dynamic e) => ManagedUser.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<ManagedUser> fetchUser(String id) async {
    final dynamic data = await _client.get(ApiEndpoints.user(id));
    return ManagedUser.fromJson(asMap(data));
  }

  @override
  Future<String> createUser(CreateUserDraft draft) async {
    final dynamic data = await _client.post(
      ApiEndpoints.users,
      body: draft.toJson(),
    );
    return asString(pick(asMap(data), <String>['userId', 'id']));
  }

  @override
  Future<void> updateUser(String id, UpdateUserDraft draft) async {
    await _client.put(ApiEndpoints.user(id), body: draft.toJson());
  }

  @override
  Future<void> deactivateUser(String id) async {
    await _client.delete(ApiEndpoints.user(id));
  }

  @override
  Future<void> activateUser(String id) async {
    await _client.post(ApiEndpoints.userActivate(id));
  }

  @override
  Future<void> resetPassword(String id, String newPassword) async {
    await _client.post(
      ApiEndpoints.userResetPassword(id),
      body: <String, dynamic>{'newPassword': newPassword},
    );
  }

  @override
  Future<List<RoleOption>> fetchRoles() async {
    final dynamic data = await _client.get(ApiEndpoints.usersRoles);
    return asList(data)
        .map((dynamic e) => RoleOption.fromJson(asMap(e)))
        .toList(growable: false);
  }
}
