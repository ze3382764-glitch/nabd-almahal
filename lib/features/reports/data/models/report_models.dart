// features/reports/data/models/report_models.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';

/// ملخّص التقارير الموحّد (استجابة `GET /reports/summary`).
@immutable
class ReportSummary {
  const ReportSummary({
    required this.from,
    required this.to,
    required this.invoiceCount,
    required this.totalSales,
    required this.totalProfit,
    required this.totalExpenses,
    required this.netProfit,
    required this.avgInvoice,
  });

  final String from;
  final String to;
  final int invoiceCount;
  final double totalSales;
  final double totalProfit;
  final double totalExpenses;
  final double netProfit;
  final double avgInvoice;

  factory ReportSummary.fromJson(Map<String, dynamic> json) {
    return ReportSummary(
      from: asString(pick(json, <String>['from'])),
      to: asString(pick(json, <String>['to'])),
      invoiceCount:
          asInt(pick(json, <String>['invoiceCount', 'invoicesCount'])) ?? 0,
      totalSales: asDouble(pick(json, <String>['totalSales', 'grossSales'])),
      totalProfit: asDouble(pick(json, <String>['totalProfit', 'grossProfit'])),
      totalExpenses:
          asDouble(pick(json, <String>['totalExpenses', 'expensesTotal'])),
      netProfit: asDouble(pick(json, <String>['netProfit'])),
      avgInvoice:
          asDouble(pick(json, <String>['avgInvoice', 'averageInvoice'])),
    );
  }

  static const ReportSummary empty = ReportSummary(
    from: '',
    to: '',
    invoiceCount: 0,
    totalSales: 0,
    totalProfit: 0,
    totalExpenses: 0,
    netProfit: 0,
    avgInvoice: 0,
  );
}

/// نقطة مبيعات يوم واحد (استجابة `GET /reports/sales_by_day`).
@immutable
class SalesByDayPoint {
  const SalesByDayPoint({
    required this.date,
    required this.invoiceCount,
    required this.totalSales,
    required this.totalProfit,
  });

  /// تاريخ اليوم بصيغة `YYYY-MM-DD`.
  final String date;
  final int invoiceCount;
  final double totalSales;
  final double totalProfit;

  /// تسمية قصيرة للرسم (اليوم/الشهر).
  String get shortLabel {
    final DateTime? parsed = DateTime.tryParse(date);
    if (parsed == null) return date;
    final String day = parsed.day.toString().padLeft(2, '0');
    final String month = parsed.month.toString().padLeft(2, '0');
    return '$day/$month';
  }

  factory SalesByDayPoint.fromJson(Map<String, dynamic> json) {
    return SalesByDayPoint(
      date: asString(pick(json, <String>['date', 'day'])),
      invoiceCount:
          asInt(pick(json, <String>['invoiceCount', 'invoicesCount'])) ?? 0,
      totalSales: asDouble(pick(json, <String>['totalSales', 'sales'])),
      totalProfit: asDouble(pick(json, <String>['totalProfit', 'profit'])),
    );
  }
}

/// منتج ضمن الأكثر مبيعًا (استجابة `GET /reports/top_products`).
@immutable
class TopProduct {
  const TopProduct({
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.totalRevenue,
    required this.totalProfit,
  });

  final String productId;
  final String productName;
  final double quantitySold;
  final double totalRevenue;
  final double totalProfit;

  factory TopProduct.fromJson(Map<String, dynamic> json) {
    return TopProduct(
      productId: asString(pick(json, <String>['productId', 'id'])),
      productName: asString(pick(json, <String>['productName', 'name'])),
      quantitySold: asDouble(pick(json, <String>['quantitySold', 'quantity'])),
      totalRevenue:
          asDouble(pick(json, <String>['totalRevenue', 'revenue', 'sales'])),
      totalProfit: asDouble(pick(json, <String>['totalProfit', 'profit'])),
    );
  }
}

/// تقرير صافي الربح (استجابة `GET /reports/net_profit`).
@immutable
class NetProfitReport {
  const NetProfitReport({
    required this.from,
    required this.to,
    required this.grossSales,
    required this.cogs,
    required this.grossProfit,
    required this.totalExpenses,
    required this.netProfit,
    required this.profitMarginPercent,
  });

  final String from;
  final String to;
  final double grossSales;
  final double cogs;
  final double grossProfit;
  final double totalExpenses;
  final double netProfit;
  final double profitMarginPercent;

  factory NetProfitReport.fromJson(Map<String, dynamic> json) {
    return NetProfitReport(
      from: asString(pick(json, <String>['from'])),
      to: asString(pick(json, <String>['to'])),
      grossSales: asDouble(pick(json, <String>['grossSales', 'totalSales'])),
      cogs: asDouble(pick(json, <String>['cogs'])),
      grossProfit: asDouble(pick(json, <String>['grossProfit', 'totalProfit'])),
      totalExpenses:
          asDouble(pick(json, <String>['totalExpenses', 'expensesTotal'])),
      netProfit: asDouble(pick(json, <String>['netProfit'])),
      profitMarginPercent:
          asDouble(pick(json, <String>['profitMarginPercent', 'marginPercent'])),
    );
  }

  static const NetProfitReport empty = NetProfitReport(
    from: '',
    to: '',
    grossSales: 0,
    cogs: 0,
    grossProfit: 0,
    totalExpenses: 0,
    netProfit: 0,
    profitMarginPercent: 0,
  );
}
