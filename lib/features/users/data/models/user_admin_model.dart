// features/users/data/models/user_admin_model.dart
import 'package:flutter/foundation.dart';

import '../../../../core/network/json.dart';

/// مستخدم مُدار في إدارة المستخدمين (UC-09).
@immutable
class ManagedUser {
  const ManagedUser({
    required this.id,
    required this.fullName,
    required this.userName,
    required this.email,
    required this.phone,
    required this.shopName,
    required this.roleId,
    required this.roleName,
    required this.isActive,
    this.lastLoginAt,
    this.createdAt,
  });

  final String id;
  final String fullName;
  final String userName;
  final String email;
  final String phone;
  final String shopName;
  final int roleId;
  final String roleName;
  final bool isActive;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;

  /// الأحرف الأولى من الاسم (لعرضها في الصورة الرمزية).
  String get initials {
    final String name = fullName.trim();
    if (name.isEmpty) return '؟';
    final List<String> parts =
        name.split(RegExp(r'\s+')).where((String p) => p.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}';
    final String first = parts.first;
    return first.length >= 2 ? first.substring(0, 2) : first;
  }

  ManagedUser copyWith({bool? isActive}) {
    return ManagedUser(
      id: id,
      fullName: fullName,
      userName: userName,
      email: email,
      phone: phone,
      shopName: shopName,
      roleId: roleId,
      roleName: roleName,
      isActive: isActive ?? this.isActive,
      lastLoginAt: lastLoginAt,
      createdAt: createdAt,
    );
  }

  factory ManagedUser.fromJson(Map<String, dynamic> json) {
    return ManagedUser(
      id: asString(pick(json, <String>['userId', 'id'])),
      fullName: asString(pick(json, <String>['fullName', 'name'])),
      userName: asString(pick(json, <String>['userName', 'username'])),
      email: asString(pick(json, <String>['email'])),
      phone: asString(pick(json, <String>['phone'])),
      shopName: asString(pick(json, <String>['shopName'])),
      roleId: asInt(pick(json, <String>['roleId'])) ?? 0,
      roleName: asString(pick(json, <String>['roleName', 'role'])),
      isActive: asBool(pick(json, <String>['isActive', 'active']), fallback: true),
      lastLoginAt: _parseDate(pick(json, <String>['lastLoginAt'])),
      createdAt: _parseDate(pick(json, <String>['createdAt'])),
    );
  }

  static DateTime? _parseDate(dynamic value) {
    final String raw = asString(value);
    return raw.isEmpty ? null : DateTime.tryParse(raw);
  }
}

/// خيار دور (من `GET /users/roles`).
@immutable
class RoleOption {
  const RoleOption({required this.id, required this.name});

  final int id;

  /// اسم الدور الإنجليزي (Owner/Cashier/InventoryManager/Admin).
  final String name;

  factory RoleOption.fromJson(Map<String, dynamic> json) {
    return RoleOption(
      id: asInt(pick(json, <String>['roleId', 'id'])) ?? 0,
      name: asString(pick(json, <String>['roleName', 'name'])),
    );
  }
}

/// مسودة إنشاء مستخدم (`POST /users`).
@immutable
class CreateUserDraft {
  const CreateUserDraft({
    required this.fullName,
    required this.userName,
    required this.password,
    required this.role,
    this.email,
    this.phone,
    this.shopName,
  });

  final String fullName;
  final String userName;
  final String password;
  final String role;
  final String? email;
  final String? phone;
  final String? shopName;

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = <String, dynamic>{
      'fullName': fullName,
      'userName': userName,
      'password': password,
      'role': role,
    };
    if (email != null && email!.isNotEmpty) json['email'] = email;
    if (phone != null && phone!.isNotEmpty) json['phone'] = phone;
    if (shopName != null && shopName!.isNotEmpty) json['shopName'] = shopName;
    return json;
  }
}

/// مسودة تحديث مستخدم (`PUT /users/{id}`) — بلا كلمة مرور.
@immutable
class UpdateUserDraft {
  const UpdateUserDraft({
    this.fullName,
    this.userName,
    this.role,
    this.email,
    this.phone,
    this.shopName,
  });

  final String? fullName;
  final String? userName;
  final String? role;
  final String? email;
  final String? phone;
  final String? shopName;

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> json = <String, dynamic>{};
    if (fullName != null) json['fullName'] = fullName;
    if (userName != null) json['userName'] = userName;
    if (role != null) json['role'] = role;
    if (email != null) json['email'] = email;
    if (phone != null) json['phone'] = phone;
    if (shopName != null) json['shopName'] = shopName;
    return json;
  }
}
