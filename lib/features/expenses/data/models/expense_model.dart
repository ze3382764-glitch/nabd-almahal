// features/expenses/data/models/expense_model.dart
import 'package:flutter/material.dart';

import '../../../../core/network/json.dart';

/// مصروف مسجَّل في المحل (استجابة `GET /expenses`).
@immutable
class Expense {
  const Expense({
    required this.id,
    required this.date,
    required this.category,
    required this.amount,
    required this.description,
    this.userName,
  });

  final String id;
  final DateTime? date;
  final String category;
  final double amount;
  final String description;
  final String? userName;

  factory Expense.fromJson(Map<String, dynamic> json) {
    return Expense(
      id: asString(pick(json, <String>['expenseId', 'id'])),
      date: DateTime.tryParse(
        asString(pick(json, <String>['expenseDate', 'date'])),
      ),
      category: asString(pick(json, <String>['category'])),
      amount: asDouble(pick(json, <String>['amount'])),
      description: asString(pick(json, <String>['description', 'notes'])),
      userName: asString(pick(json, <String>['userName'])) == ''
          ? null
          : asString(pick(json, <String>['userName'])),
    );
  }
}
