// features/reports/data/repositories/reports_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/report_models.dart';

/// واجهة مستودع التقارير (تسمح بتبديل المصدر دون المساس بالواجهة).
abstract class ReportsRepository {
  /// ملخّص موحّد لفترة زمنية.
  Future<ReportSummary> fetchSummary({
    required String from,
    required String to,
  });

  /// مبيعات/أرباح كل يوم في الفترة.
  Future<List<SalesByDayPoint>> fetchSalesByDay({
    required String from,
    required String to,
  });

  /// الأكثر مبيعًا في الفترة.
  Future<List<TopProduct>> fetchTopProducts({
    required String from,
    required String to,
    int limit = 10,
    String orderBy = 'value',
  });

  /// صافي الربح في الفترة.
  Future<NetProfitReport> fetchNetProfit({
    required String from,
    required String to,
  });
}

/// مستودع حقيقي يقرأ التقارير عبر واجهة PHP: `reports/*`.
class ReportsApiRepository implements ReportsRepository {
  ReportsApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<ReportSummary> fetchSummary({
    required String from,
    required String to,
  }) async {
    final dynamic data = await _client.get(
      ApiEndpoints.reportsSummary,
      query: <String, dynamic>{'from': from, 'to': to},
    );
    return ReportSummary.fromJson(asMap(data));
  }

  @override
  Future<List<SalesByDayPoint>> fetchSalesByDay({
    required String from,
    required String to,
  }) async {
    final dynamic data = await _client.get(
      ApiEndpoints.reportsSalesByDay,
      query: <String, dynamic>{'from': from, 'to': to},
    );
    return asList(data)
        .map((dynamic e) => SalesByDayPoint.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<List<TopProduct>> fetchTopProducts({
    required String from,
    required String to,
    int limit = 10,
    String orderBy = 'value',
  }) async {
    final dynamic data = await _client.get(
      ApiEndpoints.reportsTopProducts,
      query: <String, dynamic>{
        'from': from,
        'to': to,
        'limit': limit,
        'orderBy': orderBy,
      },
    );
    return asList(data)
        .map((dynamic e) => TopProduct.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<NetProfitReport> fetchNetProfit({
    required String from,
    required String to,
  }) async {
    final dynamic data = await _client.get(
      ApiEndpoints.reportsNetProfit,
      query: <String, dynamic>{'from': from, 'to': to},
    );
    return NetProfitReport.fromJson(asMap(data));
  }
}
