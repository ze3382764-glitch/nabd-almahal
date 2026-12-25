// features/inventory/data/models/product_model.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';

/// تصنيف المنتج.
enum ProductCategory { food, drinks, cleaning, other }

extension ProductCategoryX on ProductCategory {
  String get label {
    switch (this) {
      case ProductCategory.food:
        return 'مواد غذائية';
      case ProductCategory.drinks:
        return 'مشروبات';
      case ProductCategory.cleaning:
        return 'منظفات';
      case ProductCategory.other:
        return 'أخرى';
    }
  }

  /// المفتاح الإنجليزي المرسَل إلى الـ API.
  String get apiValue {
    switch (this) {
      case ProductCategory.food:
        return 'food';
      case ProductCategory.drinks:
        return 'drinks';
      case ProductCategory.cleaning:
        return 'cleaning';
      case ProductCategory.other:
        return 'other';
    }
  }

  /// يشتقّ التصنيف من اسم/مفتاح قادم من الواجهة (يتسامح مع العربية والإنجليزية).
  static ProductCategory fromLabel(String? raw) {
    final String value = (raw ?? '').trim();
    switch (value) {
      case 'مواد غذائية':
      case 'food':
      case 'Food':
        return ProductCategory.food;
      case 'مشروبات':
      case 'drinks':
      case 'Drinks':
        return ProductCategory.drinks;
      case 'منظفات':
      case 'cleaning':
      case 'Cleaning':
        return ProductCategory.cleaning;
      default:
        return ProductCategory.other;
    }
  }
}

/// منتج في مخزون المحل.
@immutable
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.category,
    required this.currentStock,
    required this.minStock,
    required this.costPrice,
    required this.sellingPrice,
    required this.unit,
    this.sku = '',
    this.categoryId,
    this.barcode,
    this.isActive = true,
  });

  final String id;
  final String name;
  final ProductCategory category;
  final int currentStock;
  final int minStock;
  final double costPrice;
  final double sellingPrice;
  final String unit;

  /// رمز المنتج (SKU) — مطلوب لعمليات التحديث على الخادم.
  final String sku;

  /// معرّف التصنيف على الخادم (قد يكون null إن لم يُصنّف المنتج).
  final int? categoryId;

  /// الباركود (اختياري).
  final String? barcode;

  final bool isActive;

  /// المعرّف الرقمي (لتمريره إلى `sale_create` الذي يتوقّع `productId` رقمًا).
  int get numericId => int.tryParse(id) ?? 0;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: asString(pick(json, <String>['id', 'productId', 'product_id'])),
      name: asString(pick(json, <String>['name', 'productName'])),
      category: ProductCategoryX.fromLabel(
        asString(pick(json, <String>['category', 'categoryName', 'category_name'])),
      ),
      currentStock:
          asInt(pick(json, <String>['currentStock', 'stock', 'quantity'])) ?? 0,
      minStock: asInt(
            pick(json, <String>['minStock', 'minStockLevel', 'minimumStock', 'reorderLevel']),
          ) ??
          0,
      costPrice: asDouble(pick(json, <String>['costPrice', 'cost'])),
      sellingPrice: asDouble(
        pick(json, <String>['sellingPrice', 'price', 'unitPrice', 'salePrice']),
      ),
      unit: asString(pick(json, <String>['unit']), fallback: 'قطعة'),
      sku: asString(pick(json, <String>['sku', 'SKU'])),
      categoryId: asInt(pick(json, <String>['categoryId', 'category_id'])),
      barcode: asString(pick(json, <String>['barcode', 'Barcode'])).isEmpty
          ? null
          : asString(pick(json, <String>['barcode', 'Barcode'])),
      isActive: asBool(pick(json, <String>['isActive', 'active']), fallback: true),
    );
  }
}

/// مسودة نموذج المنتج (تُرسل إلى `POST /products` و`PUT /products/{id}`).
@immutable
class ProductDraft {
  const ProductDraft({
    required this.sku,
    required this.name,
    required this.unit,
    required this.costPrice,
    required this.sellingPrice,
    required this.minStock,
    this.categoryId,
    this.barcode,
    this.currentStock,
  });

  final String sku;
  final String name;
  final String unit;
  final double costPrice;
  final double sellingPrice;
  final int minStock;
  final int? categoryId;
  final String? barcode;

  /// الكمية الابتدائية — تُرسل عند الإنشاء فقط (لا عند التعديل).
  final int? currentStock;

  /// [includeStock] = true عند الإنشاء ليشمل الكمية الابتدائية.
  Map<String, dynamic> toJson({bool includeStock = false}) {
    final Map<String, dynamic> json = <String, dynamic>{
      'sku': sku,
      'productName': name,
      'unit': unit,
      'costPrice': costPrice,
      'sellingPrice': sellingPrice,
      'minStockLevel': minStock,
    };
    if (categoryId != null && categoryId! > 0) json['categoryId'] = categoryId;
    if (barcode != null && barcode!.isNotEmpty) json['barcode'] = barcode;
    if (includeStock) json['currentStock'] = currentStock ?? 0;
    return json;
  }
}

/// تصنيف قابل للاختيار في نموذج المنتج (من `GET /categories`).
@immutable
class CategoryOption {
  const CategoryOption({required this.id, required this.name});

  /// قد يكون null للتصنيفات الاحتياطية غير المعرّفة على الخادم.
  final int? id;
  final String name;

  factory CategoryOption.fromJson(Map<String, dynamic> json) {
    return CategoryOption(
      id: asInt(pick(json, <String>['categoryId', 'id'])),
      name: asString(pick(json, <String>['categoryName', 'name'])),
    );
  }
}

/// حركة مخزون لمنتج (استجابة `GET /products/{id}/movements`).
@immutable
class StockMovement {
  const StockMovement({
    required this.id,
    required this.type,
    required this.quantity,
    this.referenceType,
    this.notes,
    this.userName,
    this.date,
  });

  final String id;
  final String type;
  final double quantity;
  final String? referenceType;
  final String? notes;
  final String? userName;
  final DateTime? date;

  /// الوصف العربي لنوع الحركة.
  String get typeLabel {
    switch (type.toUpperCase()) {
      case 'IN':
        return 'إدخال';
      case 'OUT':
        return 'إخراج';
      case 'ADJUST':
        return 'جرد';
      default:
        return type;
    }
  }

  factory StockMovement.fromJson(Map<String, dynamic> json) {
    return StockMovement(
      id: asString(pick(json, <String>['movementId', 'id'])),
      type: asString(pick(json, <String>['movementType', 'type'])),
      quantity: asDouble(pick(json, <String>['quantity'])),
      referenceType: asString(pick(json, <String>['referenceType'])),
      notes: asString(pick(json, <String>['notes'])),
      userName: asString(pick(json, <String>['userName'])),
      date: DateTime.tryParse(
        asString(pick(json, <String>['movementDate', 'date'])),
      ),
    );
  }
}

/// نتيجة تعديل المخزون (`POST /products/{id}/adjust_stock`).
@immutable
class StockAdjustResult {
  const StockAdjustResult({
    required this.productId,
    required this.newStock,
    required this.alertCreated,
  });

  final int productId;
  final double newStock;
  final bool alertCreated;

  factory StockAdjustResult.fromJson(Map<String, dynamic> json) {
    return StockAdjustResult(
      productId: asInt(pick(json, <String>['productId'])) ?? 0,
      newStock: asDouble(pick(json, <String>['newStock'])),
      alertCreated: asBool(
        pick(json, <String>['alertCreated']),
        fallback: false,
      ),
    );
  }
}
