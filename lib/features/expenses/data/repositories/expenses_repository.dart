// features/expenses/data/repositories/expenses_repository.dart
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/json.dart';
import '../models/expense_model.dart';

/// مستودع المصروفات: يحفظ مصروفًا جديدًا ويجلب قائمتها.
abstract class ExpensesRepository {
  Future<void> saveExpense({
    required String expenseDate,
    required String category,
    required double amount,
    String? description,
  });

  /// قائمة المصروفات في نطاق زمني (اختياري).
  Future<List<Expense>> fetchExpenses({
    String? from,
    String? to,
    int limit = 100,
  });
}

/// التنفيذ الفعلي عبر `POST /expenses_save` و`GET /expenses` (لدور صاحب المحل).
class ExpensesApiRepository implements ExpensesRepository {
  ExpensesApiRepository({ApiClient? client}) : _client = client ?? ApiClient();

  final ApiClient _client;

  @override
  Future<void> saveExpense({
    required String expenseDate,
    required String category,
    required double amount,
    String? description,
  }) async {
    await _client.post(
      ApiEndpoints.expensesSave,
      body: <String, dynamic>{
        'expenseDate': expenseDate,
        'category': category,
        'amount': amount,
        'description': description ?? '',
      },
    );
  }

  @override
  Future<List<Expense>> fetchExpenses({
    String? from,
    String? to,
    int limit = 100,
  }) async {
    final Map<String, dynamic> query = <String, dynamic>{'limit': limit};
    if (from != null && from.isNotEmpty) query['from'] = from;
    if (to != null && to.isNotEmpty) query['to'] = to;

    final dynamic data = await _client.get(
      ApiEndpoints.expensesList,
      query: query,
    );
    return asList(data)
        .map((dynamic e) => Expense.fromJson(asMap(e)))
        .toList(growable: false);
  }
}
