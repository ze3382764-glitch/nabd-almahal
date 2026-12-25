// features/auth/data/models/user_model.dart
import 'package:flutter/foundation.dart';

import '../../../../core/network/json.dart';
import '../../../../core/permissions/app_permissions.dart';

/// بيانات المستخدم المسجّل (من استجابة /login أو /signup).
@immutable
class UserModel {
  const UserModel({
    required this.userId,
    required this.fullName,
    required this.userName,
    required this.role,
    required this.shopName,
  });

  final int? userId;
  final String fullName;
  final String userName;

  /// مفتاح الدور الإنجليزي: Owner / Cashier / InventoryManager / Admin.
  final String role;
  final String shopName;

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      userId: asInt(pick(json, <String>['userId', 'id'])),
      fullName: asString(pick(json, <String>['fullName', 'name'])),
      userName: asString(pick(json, <String>['userName', 'username'])),
      role: asString(pick(json, <String>['role'])),
      shopName: asString(pick(json, <String>['shopName', 'storeName'])),
    );
  }

  /// التسمية العربية للدور (للعرض).
  String get roleLabel => AppRoles.toLabel(role);

  /// الأحرف الأولى للاسم (لعرض الصورة الرمزية).
  String get initials {
    final List<String> parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '؟';
    if (parts.length == 1) return parts.first.substring(0, 1);
    return '${parts[0].substring(0, 1)}${parts[1].substring(0, 1)}';
  }
}
