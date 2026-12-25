// features/alerts/data/models/alert_model.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';

/// نوع تنبيه المخزون.
class AlertTypeX {
  const AlertTypeX._();

  static const String lowStock = 'LowStock';

  /// التسمية العربية لنوع التنبيه.
  static String label(String? type) {
    switch (type) {
      case lowStock:
        return 'نقص مخزون';
      default:
        return 'تنبيه';
    }
  }
}

/// تنبيه مخزون (استجابة GET /alerts).
@immutable
class StockAlert {
  const StockAlert({
    required this.id,
    required this.productId,
    required this.productName,
    required this.alertType,
    required this.message,
    required this.isRead,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String productName;
  final String alertType;
  final String message;
  final bool isRead;
  final DateTime? createdAt;

  /// المعرّف الرقمي (لتمريره إلى `POST /alerts/{id}/read`).
  int get numericId => int.tryParse(id) ?? 0;

  String get typeLabel => AlertTypeX.label(alertType);

  StockAlert copyWith({bool? isRead}) {
    return StockAlert(
      id: id,
      productId: productId,
      productName: productName,
      alertType: alertType,
      message: message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory StockAlert.fromJson(Map<String, dynamic> json) {
    return StockAlert(
      id: asString(pick(json, <String>['alertId', 'id'])),
      productId: asString(pick(json, <String>['productId', 'product_id'])),
      productName: asString(pick(json, <String>['productName', 'name'])),
      alertType: asString(pick(json, <String>['alertType', 'type'])),
      message: asString(pick(json, <String>['message', 'text'])),
      isRead: asBool(pick(json, <String>['isRead', 'read']), fallback: false),
      createdAt:
          DateTime.tryParse(asString(pick(json, <String>['createdAt', 'date']))),
    );
  }
}
