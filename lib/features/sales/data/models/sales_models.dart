// features/sales/data/models/sales_models.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';
import '../../../../core/utils/formatters.dart';

/// طريقة دفع الفاتورة.
enum PaymentMethod {
  cash, // نقدي
  credit, // آجل
  card, // بطاقة
}

/// حالة الفاتورة.
enum InvoiceStatus {
  paid, // مدفوعة
  pending, // معلّقة (آجل لم يُسدَّد)
  cancelled, // ملغاة
}

extension PaymentMethodX on PaymentMethod {
  String get label {
    switch (this) {
      case PaymentMethod.cash:
        return 'نقدي';
      case PaymentMethod.credit:
        return 'آجل';
      case PaymentMethod.card:
        return 'بطاقة';
    }
  }
}

extension InvoiceStatusX on InvoiceStatus {
  String get label {
    switch (this) {
      case InvoiceStatus.paid:
        return 'مدفوعة';
      case InvoiceStatus.pending:
        return 'معلّقة';
      case InvoiceStatus.cancelled:
        return 'ملغاة';
    }
  }
}

/// يشتقّ طريقة الدفع من نصّ قادم من الواجهة (عربي أو إنجليزي).
PaymentMethod paymentMethodFrom(String? raw) {
  final String value = (raw ?? '').trim().toLowerCase();
  if (value == 'آجل' || value == 'credit' || value == 'debt') {
    return PaymentMethod.credit;
  }
  if (value == 'بطاقة' || value == 'card') return PaymentMethod.card;
  return PaymentMethod.cash;
}

/// يشتقّ حالة الفاتورة من نصّ قادم من الواجهة (عربي أو إنجليزي).
InvoiceStatus invoiceStatusFrom(String? raw) {
  final String value = (raw ?? '').trim().toLowerCase();
  if (value == 'ملغاة' || value == 'cancelled' || value == 'canceled') {
    return InvoiceStatus.cancelled;
  }
  if (value == 'معلّقة' || value == 'pending' || value == 'unpaid') {
    return InvoiceStatus.pending;
  }
  return InvoiceStatus.paid;
}

/// فاتورة بيع.
@immutable
class Invoice {
  const Invoice({
    required this.invoiceNumber,
    required this.customerName,
    required this.dateTime,
    required this.total,
    required this.itemCount,
    required this.paymentMethod,
    required this.status,
    this.rawDate,
  });

  final String invoiceNumber;

  /// اسم العميل أو «عميل نقدي» عند عدم التسجيل.
  final String customerName;

  /// نص العرض الجاهز (مثال: «اليوم · 10:24 ص»).
  final String dateTime;

  final double total;
  final int itemCount;
  final PaymentMethod paymentMethod;
  final InvoiceStatus status;

  /// التاريخ الفعلي (لعرض الفلاتر الزمنية بدقّة).
  final DateTime? rawDate;

  /// هل الفاتورة صادرة اليوم؟ (تُستخدم لتصفية الشرائح).
  bool get isToday {
    final DateTime? date = rawDate;
    if (date == null) return dateTime.startsWith('اليوم');
    final DateTime now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }

  factory Invoice.fromJson(Map<String, dynamic> json) {
    final DateTime? parsed = _parseDate(
      pick(json, <String>['date', 'createdAt', 'saleDate', 'dateTime']),
    );
    return Invoice(
      invoiceNumber:
          asString(pick(json, <String>['invoiceNumber', 'number', 'invoiceNo'])),
      customerName: asString(
        pick(json, <String>['customerName', 'customer']),
        fallback: 'عميل نقدي',
      ),
      dateTime: parsed != null
          ? formatInvoiceDateTime(parsed)
          : asString(pick(json, <String>['time', 'date'])),
      total: asDouble(pick(json, <String>['total', 'amount'])),
      itemCount:
          asInt(pick(json, <String>['itemCount', 'itemsCount', 'items'])) ?? 0,
      paymentMethod:
          paymentMethodFrom(asString(pick(json, <String>['paymentMethod']))),
      status: invoiceStatusFrom(asString(pick(json, <String>['status']))),
      rawDate: parsed,
    );
  }

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().replaceFirst(' ', 'T'));
  }
}

/// صنف داخل طلب إنشاء فاتورة (`POST /sale_create`).
@immutable
class SaleItemInput {
  const SaleItemInput({
    required this.productId,
    required this.quantity,
    required this.unitPrice,
  });

  final int productId;
  final int quantity;
  final double unitPrice;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'productId': productId,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };
}

/// نتيجة إنشاء فاتورة بيع كما تعيدها الواجهة.
@immutable
class SaleResult {
  const SaleResult({
    required this.saleId,
    required this.invoiceNumber,
    required this.total,
    required this.change,
    required this.lowStockAlerts,
  });

  final int saleId;
  final String invoiceNumber;
  final double total;

  /// الباقي للعميل (قد يكون سالبًا عند البيع الآجل).
  final double change;

  /// أسماء الأصناف التي وصلت لحدّ المخزون المنخفض بعد البيع.
  final List<String> lowStockAlerts;

  factory SaleResult.fromJson(Map<String, dynamic> json) {
    return SaleResult(
      saleId: asInt(pick(json, <String>['saleId', 'id'])) ?? 0,
      invoiceNumber:
          asString(pick(json, <String>['invoiceNumber', 'number', 'invoiceNo'])),
      total: asDouble(pick(json, <String>['total', 'amount'])),
      change: asDouble(pick(json, <String>['change', 'remainder'])),
      lowStockAlerts: asList(json['lowStockAlerts'])
          .map((dynamic e) => asString(asMap(e)['productName']))
          .where((String name) => name.isNotEmpty)
          .toList(growable: false),
    );
  }
}
