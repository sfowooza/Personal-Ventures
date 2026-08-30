import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import './database/drift_service.dart';

class BudgetTrackerService {
  static Future<void> trackExpense(
    AppDatabase db,
    String expenseCategory,
    double amount,
  ) async {
    try {
      final budgets = await (db.select(db.budgets)
            ..where((tbl) =>
                tbl.category.equals(expenseCategory) & tbl.isActive.equals(true)))
          .get();

      for (final budget in budgets) {
        final now = DateTime.now();
        final isWithinPeriod = _isWithinBudgetPeriod(budget, now);

        if (isWithinPeriod) {
          final newSpent = budget.spent + amount;

          await db.update(db.budgets).replace(
                BudgetData(
                  id: budget.id,
                  name: budget.name,
                  category: budget.category,
                  amount: budget.amount,
                  spent: newSpent,
                  alertThreshold: budget.alertThreshold,
                  startDate: budget.startDate,
                  endDate: budget.endDate,
                  period: budget.period,
                  isActive: budget.isActive,
                  notes: budget.notes,
                  createdAt: budget.createdAt,
                  updatedAt: now,
                ),
              );

          final percentage = (newSpent / budget.amount) * 100;
          if (percentage >= budget.alertThreshold) {
            await _notifyBudgetThreshold(db, budget, percentage);
          }
        }
      }
    } catch (e) {
      debugPrint('Budget tracking error: $e');
    }
  }

  static bool _isWithinBudgetPeriod(BudgetData budget, DateTime now) {
    return now.isAfter(budget.startDate.subtract(const Duration(days: 1))) &&
        now.isBefore(budget.endDate.add(const Duration(days: 1)));
  }

  static Future<void> _notifyBudgetThreshold(
    AppDatabase db,
    BudgetData budget,
    double percentage,
  ) async {
    final insight = AIInsightsCompanion.insert(
      generatedAt: DateTime.now(),
      type: 'budgetAlert',
      title: 'Budget Alert: ${budget.name}',
      description:
          'You have used ${percentage.toStringAsFixed(1)}% of your ${budget.name} budget (${budget.category}).',
      isRead: false,
      isActioned: false,
      actions: ['Review expenses', 'Adjust budget'],
      createdAt: DateTime.now(),
    );

    await db.into(db.aIInsights).insert(insight);
  }

  static Future<double> getBudgetProgress(AppDatabase db, int budgetId) async {
    final budgets =
        await (db.select(db.budgets)..where((tbl) => tbl.id.equals(budgetId))).get();

    if (budgets.isEmpty) return 0.0;

    final budget = budgets.first;
    if (budget.amount == 0) return 0.0;

    return (budget.spent / budget.amount) * 100;
  }

  static Future<List<BudgetData>> getOverBudgetAlerts(AppDatabase db) async {
    final budgets =
        await (db.select(db.budgets)..where((tbl) => tbl.isActive.equals(true))).get();

    return budgets.where((budget) {
      if (budget.amount == 0) return false;
      final progress = (budget.spent / budget.amount) * 100;
      return progress >= budget.alertThreshold;
    }).toList();
  }
}
