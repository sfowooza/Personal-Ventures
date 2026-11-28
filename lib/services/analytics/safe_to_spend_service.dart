import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../security/secure_storage_service.dart';

/// Safe-to-Spend calculation — available money after accounting for
/// upcoming bills, savings goals, and a minimum balance buffer.
///
/// Inspired by PocketGuard's "In My Pocket" feature.
class SafeToSpendResult {
  /// Total liquid cash (savings accounts that are active)
  final double totalCash;

  /// Upcoming bills in the next 7 days (recurring expenses due soon)
  final double upcomingBills;

  /// Total amount needed to hit savings targets this month
  final double savingsGoals;

  /// Minimum balance buffer the user wants to keep
  final double minBalance;

  /// The actual safe-to-spend amount
  final double safeToSpend;

  /// Daily safe-to-spend (safeToSpend / daysRemainingInMonth)
  final double dailySafeToSpend;

  /// Days remaining in the current month
  final int daysRemainingInMonth;

  SafeToSpendResult({
    required this.totalCash,
    required this.upcomingBills,
    required this.savingsGoals,
    required this.minBalance,
    required this.safeToSpend,
    required this.dailySafeToSpend,
    required this.daysRemainingInMonth,
  });

  bool get canSpend => safeToSpend > 0;
}

class SafeToSpendService {
  /// Stored minimum-balance buffer preference (no schema/migration needed).
  static const String minBalanceKey = 'safe_to_spend_min_balance';

  /// Returns the saved buffer, defaulting to 0 when it has never been set.
  static Future<double> getMinBalance() async {
    final value = await SecureStorageService().get(minBalanceKey);
    return double.tryParse(value ?? '') ?? 0;
  }

  /// Persist the user's minimum-balance buffer.
  static Future<void> setMinBalance(double amount) async {
    await SecureStorageService().set(minBalanceKey, amount.toString());
  }

  /// Calculate safe-to-spend for the current month.
  ///
  /// Formula: totalCash - upcomingBills - savingsGoals - minBalance
  ///
  /// [minBalance] defaults to 0; the user can edit the buffer from the card.
  /// [entityId] scopes the calculation to a business (null = personal).
  static Future<SafeToSpendResult> calculate({
    int? entityId,
    double minBalance = 0,
  }) async {
    final db = DriftService.instance;
    final now = DateTime.now();

    late final double totalCash;
    late final double upcomingBills;
    late final double savingsGoals;

    await Future.wait([
      _sumCash(db, entityId).then((v) => totalCash = v),
      _sumUpcomingBills(db, now, entityId).then((v) => upcomingBills = v),
      _sumSavingsGoals(db, entityId).then((v) => savingsGoals = v),
    ]);

    // Days remaining in month
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    final daysRemaining = endOfMonth.difference(now).inDays + 1;

    final safeToSpend = totalCash - upcomingBills - savingsGoals - minBalance;
    final dailySafeToSpend =
        daysRemaining > 0 ? safeToSpend / daysRemaining : 0.0;

    return SafeToSpendResult(
      totalCash: totalCash,
      upcomingBills: upcomingBills,
      savingsGoals: savingsGoals,
      minBalance: minBalance,
      safeToSpend: safeToSpend,
      dailySafeToSpend: dailySafeToSpend,
      daysRemainingInMonth: daysRemaining,
    );
  }

  /// Sum all active savings account balances — this is the liquid cash.
  static Future<double> _sumCash(AppDatabase db, int? entityId) async {
    final q = db.selectOnly(db.savingsAccounts)
      ..addColumns([db.savingsAccounts.currentBalance.sum()])
      ..where(db.savingsAccounts.isActive.equals(true) &
          (entityId == null
              ? db.savingsAccounts.entityId.isNull()
              : db.savingsAccounts.entityId.equals(entityId)));
    final row = await q.getSingle();
    return row.read(db.savingsAccounts.currentBalance.sum()) ?? 0;
  }

  /// Sum recurring expenses due in the next 7 days.
  /// Uses recurringDay and recurringFrequency to estimate the next due date,
  /// since the expenses table doesn't have a nextDueDate column.
  static Future<double> _sumUpcomingBills(
    AppDatabase db,
    DateTime now,
    int? entityId,
  ) async {
    final q = db.select(db.expenses)
      ..where((tbl) =>
          tbl.isRecurring.equals(true) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    final recurring = await q.get();

    final sevenDaysLater = now.add(const Duration(days: 7));
    double total = 0;

    for (final expense in recurring) {
      final nextDue = _estimateNextDueDate(
        now: now,
        recurringDay: expense.recurringDay,
        recurringFrequency: expense.recurringFrequency,
        lastPaid: expense.dateSpent,
      );
      if (nextDue != null &&
          nextDue.isAfter(now.subtract(const Duration(days: 1))) &&
          nextDue.isBefore(sevenDaysLater)) {
        // Bills are UGX totals; legacy rows fall back to their raw amount.
        total += expense.baseAmount ?? expense.amount;
      }
    }
    return total;
  }

  /// Estimate the next due date for a recurring expense based on its
  /// frequency and day-of-period. Returns null if it can't be determined.
  static DateTime? _estimateNextDueDate({
    required DateTime now,
    int? recurringDay,
    String? recurringFrequency,
    required DateTime lastPaid,
  }) {
    if (recurringFrequency == null) return null;

    switch (recurringFrequency.toLowerCase()) {
      case 'daily':
        return now.add(const Duration(days: 1));
      case 'weekly':
        return now.add(const Duration(days: 7));
      case 'monthly':
        final day = recurringDay ?? lastPaid.day;
        // Next occurrence of this day-of-month
        DateTime next = DateTime(now.year, now.month, day);
        if (next.isBefore(now) || next.isAtSameMomentAs(now)) {
          next = DateTime(now.year, now.month + 1, day);
        }
        return next;
      case 'yearly':
        return DateTime(now.year + 1, lastPaid.month, lastPaid.day);
      default:
        return null;
    }
  }

  /// Sum the monthly contribution needed for savings accounts with targets.
  /// If a savings account has a targetAmount and targetDate, calculate
  /// the monthly contribution needed. Otherwise, use a default 10% of
  /// the current balance as a suggested savings goal.
  static Future<double> _sumSavingsGoals(
    AppDatabase db,
    int? entityId,
  ) async {
    final q = db.select(db.savingsAccounts)
      ..where((tbl) =>
          tbl.isActive.equals(true) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    final accounts = await q.get();

    double total = 0;
    final now = DateTime.now();
    for (final account in accounts) {
      // If the account has a target amount and maturity date, calculate
      // the remaining monthly contribution.
      if (account.targetAmount > 0) {
        final remaining = account.targetAmount - account.currentBalance;
        if (remaining <= 0) continue; // goal already met

        if (account.maturityDate != null &&
            account.maturityDate!.isAfter(now)) {
          final monthsLeft = (account.maturityDate!.year - now.year) * 12 +
              (account.maturityDate!.month - now.month);
          if (monthsLeft > 0) {
            total += remaining / monthsLeft;
          }
        }
      }
    }
    return total;
  }
}
