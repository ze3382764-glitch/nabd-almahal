// features/alerts/data/repositories/alerts_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/alert_model.dart';

/// واجهة مستودع تنبيهات المخزون.
abstract class AlertsRepository {
  /// جلب التنبيهات، مع تصفية اختيارية بحالة القراءة.
  Future<List<StockAlert>> fetchAlerts({bool? isRead, int limit = 100});

  /// تعليم تنبيه كمقروء.
  Future<void> markRead(String id);

  /// عدد التنبيهات غير المقروءة (للشارة).
  Future<int> fetchUnreadCount();

  /// فحص المخزون وإنشاء تنبيهات نقص المخزون، ويُعيد عدد المُنشأة.
  Future<int> scan();
}

/// مستودع حقيقي عبر واجهة PHP `/alerts`.
class AlertsApiRepository implements AlertsRepository {
  AlertsApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<List<StockAlert>> fetchAlerts({bool? isRead, int limit = 100}) async {
    final Map<String, dynamic> query = <String, dynamic>{'limit': limit};
    if (isRead != null) query['isRead'] = isRead ? 1 : 0;

    final dynamic data = await _client.get(ApiEndpoints.alerts, query: query);
    return asList(data)
        .map((dynamic e) => StockAlert.fromJson(asMap(e)))
        .toList(growable: false);
  }

  @override
  Future<void> markRead(String id) async {
    await _client.post(ApiEndpoints.alertRead(id));
  }

  @override
  Future<int> fetchUnreadCount() async {
    final dynamic data = await _client.get(ApiEndpoints.alertsCount);
    return asInt(pick(asMap(data), <String>['unread', 'count'])) ?? 0;
  }

  @override
  Future<int> scan() async {
    final dynamic data = await _client.post(ApiEndpoints.alertsScan);
    return asInt(pick(asMap(data), <String>['created', 'count'])) ?? 0;
  }
}
