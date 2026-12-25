// features/sales/data/repositories/sales_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/sales_models.dart';

/// واجهة مستودع المبيعات (تسمح بتبديل المصدر دون المساس بالواجهة).
abstract class SalesRepository {
  Future<List<Invoice>> fetchInvoices({String? from, String? to, int limit = 50});

  /// يُنشئ فاتورة بيع جديدة ويعيد نتيجتها (رقم الفاتورة، الإجمالي، وتنبيهات المخزون).
  Future<SaleResult> createSale({
    required String customerName,
    required PaymentMethod paymentMethod,
    required double discount,
    required double paidAmount,
    required List<SaleItemInput> items,
  });
}

/// مستودع حقيقي يقرأ الفواتير من واجهة PHP: `GET /sales_list`.
class SalesApiRepository implements SalesRepository {
  SalesApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<List<Invoice>> fetchInvoices({
    String? from,
    String? to,
    int limit = 50,
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{'limit': limit};
    if (from != null && from.isNotEmpty) query['from'] = from;
    if (to != null && to.isNotEmpty) query['to'] = to;

    final dynamic data = await _client.get(ApiEndpoints.salesList, query: query);
    return asList(data)
        .map((dynamic e) => Invoice.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<SaleResult> createSale({
    required String customerName,
    required PaymentMethod paymentMethod,
    required double discount,
    required double paidAmount,
    required List<SaleItemInput> items,
  }) async {
    final dynamic data = await _client.post(
      ApiEndpoints.saleCreate,
      body: <String, dynamic>{
        'customerName': customerName,
        'paymentMethod': paymentMethod.label,
        'discount': discount,
        'paidAmount': paidAmount,
        'items': items.map((SaleItemInput item) => item.toJson()).toList(),
      },
    );
    return SaleResult.fromJson(asMap(data));
  }
}
