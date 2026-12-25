// features/dashboard/data/repositories/dashboard_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/dashboard_models.dart';

/// واجهة مستودع لوحة التحكّم (تسمح بتبديل المصدر دون المساس بالواجهة).
abstract class DashboardRepository {
  Future<DashboardSummary> fetchSummary();
}

/// مستودع حقيقي يقرأ ملخّص اللوحة من واجهة PHP: `GET /dashboard`.
class DashboardApiRepository implements DashboardRepository {
  DashboardApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<DashboardSummary> fetchSummary() async {
    final dynamic data = await _client.get(ApiEndpoints.dashboard);
    return DashboardSummary.fromJson(asMap(data));
  }
}
