// features/dashboard/data/models/dashboard_models.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';

/// مؤشّر أداء رئيسي في لوحة "نبض المحل".
///
/// [deltaPercent] و[isPositive] قابلان لأن يكونا `null` لأن الخادم لا يوفّر
/// نسب تغيّر دائمًا؛ عند غيابهما تُخفى شريحة التغيّر في [KpiCard].
@immutable
class DashboardKpi {
  const DashboardKpi({
    required this.title,
    required this.value,
    required this.icon,
    this.deltaPercent,
    this.isPositive,
  });

  final String title;
  final String value;
  final IconData icon;
  final double? deltaPercent;
  final bool? isPositive;
}

/// نقطة مبيعات/ربح ليوم واحد تُستخدم لرسم المخطّط الخطّي.
@immutable
class DailySalesPoint {
  const DailySalesPoint({required this.date, required this.amount});

  /// اسم اليوم بالعربية (السبت … الجمعة).
  final String date;
  final double amount;

  factory DailySalesPoint.fromJson(Map<String, dynamic> json) {
    return DailySalesPoint(
      date: asString(pick(json, <String>['dayLabel', 'day', 'date', 'label'])),
      amount: asDouble(pick(json, <String>['amount', 'profit', 'value', 'total'])),
    );
  }
}

/// صنف وصل إلى حدّ إعادة الطلب أو باقتراب منه.
@immutable
class LowStockItem {
  const LowStockItem({
    required this.productName,
    required this.currentStock,
    required this.minStock,
    required this.unit,
  });

  final String productName;
  final int currentStock;
  final int minStock;
  final String unit;

  factory LowStockItem.fromJson(Map<String, dynamic> json) {
    return LowStockItem(
      productName: asString(pick(json, <String>['productName', 'name'])),
      currentStock:
          asInt(pick(json, <String>['currentStock', 'stock', 'quantity'])) ?? 0,
      minStock: asInt(pick(json, <String>['minStock', 'minimum', 'min'])) ?? 0,
      unit: asString(pick(json, <String>['unit']), fallback: 'قطعة'),
    );
  }
}

/// فاتورة مختصرة في قائمة "آخر الفواتير".
@immutable
class RecentSale {
  const RecentSale({
    required this.invoiceNumber,
    required this.time,
    required this.total,
    required this.itemCount,
  });

  final String invoiceNumber;
  final String time;
  final double total;
  final int itemCount;

  factory RecentSale.fromJson(Map<String, dynamic> json) {
    return RecentSale(
      invoiceNumber:
          asString(pick(json, <String>['invoiceNumber', 'number', 'invoice'])),
      time: asString(pick(json, <String>['time', 'date', 'createdAt'])),
      total: asDouble(pick(json, <String>['total', 'amount'])),
      itemCount:
          asInt(pick(json, <String>['itemCount', 'itemsCount', 'items'])) ?? 0,
    );
  }
}

/// ملخّص لوحة التحكّم كاملًا (استجابة GET /dashboard).
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.todaySales,
    required this.todayProfit,
    required this.todayInvoicesCount,
    required this.lowStockCount,
    required this.weeklyProfit,
    required this.recentSales,
    required this.lowStock,
  });

  final double todaySales;
  final double todayProfit;
  final int todayInvoicesCount;
  final int lowStockCount;
  final List<DailySalesPoint> weeklyProfit;
  final List<RecentSale> recentSales;
  final List<LowStockItem> lowStock;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    return DashboardSummary(
      todaySales: asDouble(pick(json, <String>['todaySales', 'salesToday'])),
      todayProfit: asDouble(pick(json, <String>['todayProfit', 'profitToday'])),
      todayInvoicesCount: asInt(
            pick(json, <String>['todayInvoicesCount', 'invoicesCount']),
          ) ??
          0,
      lowStockCount:
          asInt(pick(json, <String>['lowStockCount', 'lowStockItems'])) ?? 0,
      weeklyProfit: asList(pick(json, <String>['weeklyProfit', 'weeklySales']))
          .map((dynamic e) => DailySalesPoint.fromJson(asMap(e)))
          .toList(growable: false),
      recentSales: asList(pick(json, <String>['recentSales', 'lastSales']))
          .map((dynamic e) => RecentSale.fromJson(asMap(e)))
          .toList(growable: false),
      lowStock: asList(pick(json, <String>['lowStock', 'lowStockProducts']))
          .map((dynamic e) => LowStockItem.fromJson(asMap(e)))
          .toList(growable: false),
    );
  }

  static const DashboardSummary empty = DashboardSummary(
    todaySales: 0,
    todayProfit: 0,
    todayInvoicesCount: 0,
    lowStockCount: 0,
    weeklyProfit: <DailySalesPoint>[],
    recentSales: <RecentSale>[],
    lowStock: <LowStockItem>[],
  );
}
