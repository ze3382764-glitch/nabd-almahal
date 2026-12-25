// features/inventory/data/repositories/inventory_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/product_model.dart';

/// واجهة مستودع المخزون (تسمح بتبديل المصدر دون المساس بالواجهة).
abstract class InventoryRepository {
  Future<List<Product>> fetchProducts({String? search, bool lowStock = false});

  /// تصنيفات المنتجات (من `GET /categories`).
  Future<List<CategoryOption>> fetchCategories();

  /// إنشاء منتج جديد، ويُعيد معرّفه الرقمي.
  Future<int> createProduct(ProductDraft draft);

  /// تحديث بيانات منتج قائم.
  Future<void> updateProduct(String id, ProductDraft draft);

  /// إيقاف منتج (حذف منطقي).
  Future<void> deactivateProduct(String id);

  /// تعديل كمية المخزون (إدخال/إخراج/جرد).
  Future<StockAdjustResult> adjustStock(
    String id, {
    required String movementType,
    required double quantity,
    String? notes,
  });

  /// سجل حركات المخزون لمنتج.
  Future<List<StockMovement>> fetchMovements(
    String id, {
    String? from,
    String? to,
    int limit = 100,
  });
}

/// مستودع حقيقي يقرأ ويكتب عبر واجهة PHP: `products`.
class InventoryApiRepository implements InventoryRepository {
  InventoryApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<List<Product>> fetchProducts({
    String? search,
    bool lowStock = false,
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{};
    final String term = search?.trim() ?? '';
    if (term.isNotEmpty) query['search'] = term;
    if (lowStock) query['lowStock'] = 1;

    final dynamic data = await _client.get(
      ApiEndpoints.products,
      query: query.isEmpty ? null : query,
    );
    return asList(data)
        .map((dynamic e) => Product.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<List<CategoryOption>> fetchCategories() async {
    final dynamic data = await _client.get(ApiEndpoints.categories);
    return asList(data)
        .map((dynamic e) => CategoryOption.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<int> createProduct(ProductDraft draft) async {
    final dynamic data = await _client.post(
      ApiEndpoints.products,
      body: draft.toJson(includeStock: true),
    );
    return asInt(pick(asMap(data), <String>['productId', 'id'])) ?? 0;
  }

  @override
  Future<void> updateProduct(String id, ProductDraft draft) async {
    await _client.put(
      ApiEndpoints.product(id),
      body: draft.toJson(),
    );
  }

  @override
  Future<void> deactivateProduct(String id) async {
    await _client.delete(ApiEndpoints.product(id));
  }

  @override
  Future<StockAdjustResult> adjustStock(
    String id, {
    required String movementType,
    required double quantity,
    String? notes,
  }) async {
    final dynamic data = await _client.post(
      ApiEndpoints.adjustStock(id),
      body: <String, dynamic>{
        'movementType': movementType,
        'quantity': quantity,
        'notes': notes ?? '',
      },
    );
    return StockAdjustResult.fromJson(asMap(data));
  }

  @override
  Future<List<StockMovement>> fetchMovements(
    String id, {
    String? from,
    String? to,
    int limit = 100,
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{'limit': limit};
    if (from != null && from.isNotEmpty) query['from'] = from;
    if (to != null && to.isNotEmpty) query['to'] = to;

    final dynamic data = await _client.get(
      ApiEndpoints.productMovements(id),
      query: query,
    );
    return asList(data)
        .map((dynamic e) => StockMovement.fromJson(asMap(e)))
        .toList(growable: false);
  }
}
