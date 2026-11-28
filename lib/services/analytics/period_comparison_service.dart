import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../../core/constants/enums.dart';

/// Period comparison data — current period vs previous period.
class PeriodComparison {
  final double currentIncome;
  final double previousIncome;
  final double currentExpenses;
  final double previousExpenses;
  final double currentSavingsRate;
  final double previousSavingsRate;
  final double currentNetWorth;
  final double previousNetWorth;

  double get incomeDelta => currentIncome - previousIncome;
  double get incomeDeltaPercent =>
      previousIncome != 0 ? (incomeDelta / previousIncome * 100) : 0;

  double get expenseDelta => currentExpenses - previousExpenses;
  double get expenseDeltaPercent =>
      previousExpenses != 0 ? (expenseDelta / previousExpenses * 100) : 0;

  double get savingsRateDelta => currentSavingsRate - previousSavingsRate;

  double get netWorthDelta => currentNetWorth - previousNetWorth;
  double get netWorthDeltaPercent =>
      previousNetWorth != 0 ? (netWorthDelta / previousNetWorth * 100) : 0;

  /// Income went up (good)
  bool get incomeImproved => incomeDelta > 0;

  /// Expenses went down (good)
  bool get expensesImproved => expenseDelta < 0;

  /// Savings rate went up (good)
  bool get savingsRateImproved => savingsRateDelta > 0;

  /// Net worth went up (good)
  bool get netWorthImproved => netWorthDelta > 0;

  const PeriodComparison({
    required this.currentIncome,
    required this.previousIncome,
    required this.currentExpenses,
    required this.previousExpenses,
    required this.currentSavingsRate,
    required this.previousSavingsRate,
    required this.currentNetWorth,
    required this.previousNetWorth,
  });
}

/// Service that fetches current and previous period data for comparison.
class PeriodComparisonService {
  /// Fetch comparison data for the given date ranges.
  /// [currentStart]/[currentEnd] = the selected period
  /// [previousStart]/[previousEnd] = the equivalent previous period
  static Future<PeriodComparison> fetchComparison({
    required DateTime currentStart,
    required DateTime currentEnd,
    required DateTime previousStart,
    required DateTime previousEnd,
    int? entityId,
  }) async {
    final db = DriftService.instance;

    // Fetch current and previous period data in parallel
    late final double curIncome;
    late final double curExpenses;
    late final double prevIncome;
    late final double prevExpenses;
    late final double curAssets;
    late final double curLiabilities;
    late final double prevAssets;
    late final double prevLiabilities;

    await Future.wait([
      _sumIncome(db, currentStart, currentEnd, entityId)
          .then((v) => curIncome = v),
      _sumExpenses(db, currentStart, currentEnd, entityId)
          .then((v) => curExpenses = v),
      _sumIncome(db, previousStart, previousEnd, entityId)
          .then((v) => prevIncome = v),
      _sumExpenses(db, previousStart, previousEnd, entityId)
          .then((v) => prevExpenses = v),
      _sumAssets(db, entityId).then((v) => curAssets = v),
      _sumLiabilities(db, entityId).then((v) => curLiabilities = v),
      // Assets and liabilities are point-in-time, so previous period
      // uses the same totals (we don't have historical snapshots yet).
      // When NetWorthHistory has data, we can use the snapshot from the
      // end of the previous period instead.
      Future.value(0.0).then((v) => prevAssets = v),
      Future.value(0.0).then((v) => prevLiabilities = v),
    ]);

    final curSavingsRate =
        curIncome > 0 ? ((curIncome - curExpenses) / curIncome * 100) : 0.0;
    final prevSavingsRate =
        prevIncome > 0 ? ((prevIncome - prevExpenses) / prevIncome * 100) : 0.0;

    return PeriodComparison(
      currentIncome: curIncome,
      previousIncome: prevIncome,
      currentExpenses: curExpenses,
      previousExpenses: prevExpenses,
      currentSavingsRate: curSavingsRate,
      previousSavingsRate: prevSavingsRate,
      currentNetWorth: curAssets - curLiabilities,
      previousNetWorth: prevAssets - prevLiabilities,
    );
  }

  static Future<double> _sumIncome(
    AppDatabase db,
    DateTime start,
    DateTime end,
    int? entityId,
  ) async {
    final baseAmount = CustomExpression<double>(
      'COALESCE(base_amount, amount)',
    );
    final q = db.selectOnly(db.incomes)
      ..addColumns([baseAmount.sum()])
      ..where(db.incomes.dateEarned
              .isBiggerThanValue(start.subtract(const Duration(days: 1))) &
          db.incomes.dateEarned
              .isSmallerThanValue(end.add(const Duration(days: 1))) &
          db.incomes.status.equals(IncomeStatus.received.name) &
          (entityId == null
              ? db.incomes.entityId.isNull()
              : db.incomes.entityId.equals(entityId)));
    final row = await q.getSingle();
    return row.read(baseAmount.sum()) ?? 0;
  }

  static Future<double> _sumExpenses(
    AppDatabase db,
    DateTime start,
    DateTime end,
    int? entityId,
  ) async {
    final baseAmount = CustomExpression<double>(
      'COALESCE(base_amount, amount)',
    );
    final q = db.selectOnly(db.expenses)
      ..addColumns([baseAmount.sum()])
      ..where(db.expenses.dateSpent
              .isBiggerThanValue(start.subtract(const Duration(days: 1))) &
          db.expenses.dateSpent
              .isSmallerThanValue(end.add(const Duration(days: 1))) &
          (entityId == null
              ? db.expenses.entityId.isNull()
              : db.expenses.entityId.equals(entityId)));
    final row = await q.getSingle();
    return row.read(baseAmount.sum()) ?? 0;
  }

  static Future<double> _sumAssets(AppDatabase db, int? entityId) async {
    late final double savings;
    late final double investments;
    await Future.wait([
      _sumSavings(db, entityId).then((v) => savings = v),
      _sumInvestments(db, entityId).then((v) => investments = v),
    ]);
    return savings + investments;
  }

  static Future<double> _sumSavings(AppDatabase db, int? entityId) async {
    final q = db.selectOnly(db.savingsAccounts)
      ..addColumns([db.savingsAccounts.currentBalance.sum()])
      ..where(db.savingsAccounts.isActive.equals(true) &
          (entityId == null
              ? db.savingsAccounts.entityId.isNull()
              : db.savingsAccounts.entityId.equals(entityId)));
    final row = await q.getSingle();
    return row.read(db.savingsAccounts.currentBalance.sum()) ?? 0;
  }

  static Future<double> _sumInvestments(AppDatabase db, int? entityId) async {
    final q = db.selectOnly(db.investments)
      ..addColumns([db.investments.currentValue.sum()])
      ..where(db.investments.status.equals(InvestmentStatus.active.name) &
          (entityId == null
              ? db.investments.entityId.isNull()
              : db.investments.entityId.equals(entityId)));
    final row = await q.getSingle();
    return row.read(db.investments.currentValue.sum()) ?? 0;
  }

  static Future<double> _sumLiabilities(AppDatabase db, int? entityId) async {
    // Total debt owed (creditors) minus debt owed to you (debtors)
    late final double creditors;
    late final double debtors;
    await Future.wait([
      _sumCreditors(db, entityId).then((v) => creditors = v),
      _sumDebtors(db, entityId).then((v) => debtors = v),
    ]);
    return creditors - debtors;
  }

  static Future<double> _sumCreditors(AppDatabase db, int? entityId) async {
    final q = db.selectOnly(db.creditors)
      ..addColumns([db.creditors.amountOwed.sum()])
      ..where(db.creditors.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? db.creditors.entityId.isNull()
              : db.creditors.entityId.equals(entityId)));
    final row = await q.getSingle();
    final owed = row.read(db.creditors.amountOwed.sum()) ?? 0;

    final q2 = db.selectOnly(db.creditors)
      ..addColumns([db.creditors.amountPaid.sum()])
      ..where(db.creditors.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? db.creditors.entityId.isNull()
              : db.creditors.entityId.equals(entityId)));
    final row2 = await q2.getSingle();
    final paid = row2.read(db.creditors.amountPaid.sum()) ?? 0;

    return owed - paid;
  }

  static Future<double> _sumDebtors(AppDatabase db, int? entityId) async {
    final q = db.selectOnly(db.debtors)
      ..addColumns([db.debtors.amountOwed.sum()])
      ..where(db.debtors.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? db.debtors.entityId.isNull()
              : db.debtors.entityId.equals(entityId)));
    final row = await q.getSingle();
    final owed = row.read(db.debtors.amountOwed.sum()) ?? 0;

    final q2 = db.selectOnly(db.debtors)
      ..addColumns([db.debtors.amountRepaid.sum()])
      ..where(db.debtors.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? db.debtors.entityId.isNull()
              : db.debtors.entityId.equals(entityId)));
    final row2 = await q2.getSingle();
    final repaid = row2.read(db.debtors.amountRepaid.sum()) ?? 0;

    return owed - repaid;
  }
}
