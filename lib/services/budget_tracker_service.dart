import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import './database/drift_service.dart';

class BudgetTrackerService {
  /// Recompute spending from the expense table and emit at most one in-app
  /// insight per threshold tier: the budget's configured threshold and an
  /// explicit 100% "budget exceeded" tier.
  static Future<void> trackExpense(
    AppDatabase db,
    String expenseCategory,
    double amount,
  ) async {
    try {
      final budgets = await (db.select(db.budgets)
            ..where((tbl) =>
                tbl.category.equals(expenseCategory) &
                tbl.isActive.equals(true)))
          .get();

      for (final budget in budgets) {
        final now = DateTime.now();
        if (!_isWithinBudgetPeriod(budget, now)) continue;

        // Derive spent from source-of-truth expenses instead of incrementing a
        // cached value (which drifts after edits/deletes/imports).
        final newSpent = await _spentForBudget(db, budget);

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

        if (budget.amount <= 0) continue;
        final percentage = (newSpent / budget.amount) * 100;
        final warningThreshold =
            budget.alertThreshold > 0 ? budget.alertThreshold : 80.0;

        if (percentage >= 100) {
          await _notifyOnce(db, budget, percentage, exceeded: true);
        } else if (percentage >= warningThreshold) {
          await _clearInsight(db, budget, exceeded: true);
          await _notifyOnce(db, budget, percentage, exceeded: false);
        } else {
          // Back below the warning tier (expense edited/deleted): let it fire
          // again on the next crossing.
          await _clearInsight(db, budget, exceeded: false);
          await _clearInsight(db, budget, exceeded: true);
        }
      }
    } catch (e) {
      debugPrint('Budget tracking error: $e');
    }
  }

  /// Sum expenses for the budget's category inside its (padded) period.
  static Future<double> _spentForBudget(
    AppDatabase db,
    BudgetData budget,
  ) async {
    final from = budget.startDate.subtract(const Duration(days: 1));
    final to = budget.endDate.add(const Duration(days: 1));
    final expenses = await (db.select(db.expenses)
          ..where((tbl) =>
              tbl.category.equals(budget.category) &
              tbl.dateSpent.isBetweenValues(from, to)))
        .get();
    // Budget amounts are UGX; prefer the base amount captured at write time.
    // Legacy rows without one are already UGX, so their raw amount is correct.
    return expenses.fold<double>(
        0, (sum, expense) => sum + (expense.baseAmount ?? expense.amount));
  }

  static bool _isWithinBudgetPeriod(BudgetData budget, DateTime now) {
    return now.isAfter(budget.startDate.subtract(const Duration(days: 1))) &&
        now.isBefore(budget.endDate.add(const Duration(days: 1)));
  }

  static String _insightTitle(BudgetData budget, bool exceeded) => exceeded
      ? 'Budget Exceeded: ${budget.name}'
      : 'Budget Alert: ${budget.name}';

  /// Insert an insight only if this tier has not already fired.
  static Future<void> _notifyOnce(
    AppDatabase db,
    BudgetData budget,
    double percentage, {
    required bool exceeded,
  }) async {
    final title = _insightTitle(budget, exceeded);
    final existing = await (db.select(db.aIInsights)
          ..where((tbl) =>
              tbl.type.equals('budgetAlert') & tbl.title.equals(title)))
        .get();
    if (existing.isNotEmpty) return;

    final insight = AIInsightsCompanion.insert(
      generatedAt: DateTime.now(),
      type: 'budgetAlert',
      title: title,
      description: exceeded
          ? 'You have exceeded your ${budget.name} budget (${budget.category}) at ${percentage.toStringAsFixed(1)}% of ${budget.amount.toStringAsFixed(0)}.'
          : 'You have used ${percentage.toStringAsFixed(1)}% of your ${budget.name} budget (${budget.category}).',
      isRead: false,
      isActioned: false,
      actions: ['Review expenses', 'Adjust budget'],
      createdAt: DateTime.now(),
    );

    await db.into(db.aIInsights).insert(insight);
  }

  /// Remove a tier's insight so it can fire again after a future crossing.
  static Future<void> _clearInsight(
    AppDatabase db,
    BudgetData budget, {
    required bool exceeded,
  }) async {
    final title = _insightTitle(budget, exceeded);
    await (db.delete(db.aIInsights)
          ..where((tbl) =>
              tbl.type.equals('budgetAlert') & tbl.title.equals(title)))
        .go();
  }

  static Future<double> getBudgetProgress(AppDatabase db, int budgetId) async {
    final budgets = await (db.select(db.budgets)
          ..where((tbl) => tbl.id.equals(budgetId)))
        .get();

    if (budgets.isEmpty) return 0.0;

    final budget = budgets.first;
    if (budget.amount == 0) return 0.0;

    return (budget.spent / budget.amount) * 100;
  }

  static Future<List<BudgetData>> getOverBudgetAlerts(AppDatabase db) async {
    final budgets = await (db.select(db.budgets)
          ..where((tbl) => tbl.isActive.equals(true)))
        .get();

    return budgets.where((budget) {
      if (budget.amount == 0) return false;
      final progress = (budget.spent / budget.amount) * 100;
      return progress >= budget.alertThreshold;
    }).toList();
  }
}
