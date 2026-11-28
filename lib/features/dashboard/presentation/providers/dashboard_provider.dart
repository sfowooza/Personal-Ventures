import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/currency/exchange_rate_service.dart';
import '../../../../services/splits/split_allocation_service.dart';
import 'period_filter_provider.dart';

part 'dashboard_provider.g.dart';

/// Unified transaction item for recent transactions list
class UnifiedTransaction {
  final int id;
  final DateTime date;
  final double amount;
  final String description;
  final String type; // 'income' or 'expense'
  final String? category;
  final String entityTable; // 'incomes' or 'expenses'

  /// Currency of [amount] as originally entered. List rows show this code;
  /// only totals are expressed in the base currency (UGX).
  final String currencyCode;

  const UnifiedTransaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.description,
    required this.type,
    this.category,
    required this.entityTable,
    required this.currencyCode,
  });
}

@riverpod
class DashboardNotifier extends _$DashboardNotifier {
  @override
  FutureOr<DashboardData> build() async {
    // Watch entity context to reload when entity changes
    ref.watch(entityContextProvider);
    // Watch splits so editing a split refreshes the category breakdown.
    ref.watch(transactionSplitsProvider);
    // Watch period filter so the dashboard re-fetches when the user
    // switches between day / week / month / year or navigates prev/next.
    ref.watch(periodFilterNotifierProvider);
    // Totals use the base amount stored at write time; no read-time rates.
    try {
      return await _fetchDashboardData();
    } catch (e, st) {
      debugPrint('DashboardNotifier.build ERROR: $e');
      debugPrint('Stack: $st');
      rethrow;
    }
  }

  int? get _entityId => ref.read(entityContextProvider);

  /// Base-currency value of a stored row. Legacy rows have no [baseAmount]
  /// (they predate multi-currency) and their [amount] is already UGX.
  static double _baseAmount(dynamic item) =>
      (item.baseAmount as double?) ?? (item.amount as double);

  Future<DashboardData> _fetchDashboardData() async {
    final db = DriftService.instance;
    final entityId = _entityId;

    // Date range comes from the period filter (day/week/month/year).
    final periodState = ref.read(periodFilterNotifierProvider);
    final range = periodState.dateRange;
    final startDate = range.start;
    final endDate = range.end;

    // Run all independent queries in parallel — 8 queries at once
    // instead of 8 sequential round-trips. Use typed locals so the
    // compiler knows the element types.
    late final List incomeList;
    late final List expenseList;
    late final List investmentList;
    late final List savingsList;
    late final List creditors;
    late final List debtors;
    late final List recentIncomes;
    late final List recentExpenses;

    await Future.wait([
      _queryIncomes(db, startDate, endDate, entityId)
          .then((v) => incomeList = v),
      _queryExpenses(db, startDate, endDate, entityId)
          .then((v) => expenseList = v),
      _queryInvestments(db, entityId).then((v) => investmentList = v),
      _querySavings(db, entityId).then((v) => savingsList = v),
      _queryCreditors(db, entityId).then((v) => creditors = v),
      _queryDebtors(db, entityId).then((v) => debtors = v),
      _queryRecentIncomes(db, entityId).then((v) => recentIncomes = v),
      _queryRecentExpenses(db, entityId).then((v) => recentExpenses = v),
    ]);

    final totalIncome =
        incomeList.fold<double>(0, (sum, item) => sum + _baseAmount(item));
    final totalExpenses =
        expenseList.fold<double>(0, (sum, item) => sum + _baseAmount(item));
    final totalInvestments =
        investmentList.fold<double>(0, (sum, item) => sum + item.currentValue);
    final totalSavings =
        savingsList.fold<double>(0, (sum, item) => sum + item.currentBalance);
    final totalDebtOwed = creditors.fold<double>(
        0, (sum, item) => sum + (item.amountOwed - item.amountPaid));
    final totalDebtOwedToYou = debtors.fold<double>(
        0, (sum, item) => sum + (item.amountOwed - item.amountRepaid));

    // Convert to unified transactions
    final unifiedTransactions = <UnifiedTransaction>[];
    for (final income in recentIncomes) {
      unifiedTransactions.add(UnifiedTransaction(
        id: income.id,
        date: income.dateEarned,
        // Rows show what the user entered, in the currency they entered it in.
        amount: income.amount,
        description: income.description,
        type: 'income',
        category: income.type,
        entityTable: 'incomes',
        currencyCode: income.currencyCode ?? baseCurrencyCode,
      ));
    }
    for (final expense in recentExpenses) {
      unifiedTransactions.add(UnifiedTransaction(
        id: expense.id,
        date: expense.dateSpent,
        amount: expense.amount,
        description: expense.description,
        type: 'expense',
        category: expense.category,
        entityTable: 'expenses',
        currencyCode: expense.currencyCode ?? baseCurrencyCode,
      ));
    }

    // Sort by date (most recent first) and take top 10
    unifiedTransactions.sort((a, b) => b.date.compareTo(a.date));
    final recentTransactions = unifiedTransactions.take(10).toList();

    // Expense breakdown by category. Split expenses are distributed across
    // their split categories proportionally to their persisted base amounts;
    // unsplit expenses keep their own category. The parent base total stays
    // authoritative, so this breakdown still sums to totalExpenses.
    final splitRows = ref.read(transactionSplitsProvider).value ??
        const <TransactionSplitData>[];
    final splitTotals = SplitAllocationService.computeCategoryTotals(
      expenseList.map(
        (e) => SplitAllocationService.fromExpenseData(e as ExpenseData),
      ),
      splitRows.map(SplitAllocationService.fromSplitData),
      (amount, _) =>
          amount, // persisted split baseAmount is used; legacy rows are UGX
      knownCategories: ExpenseCategory.values.map((e) => e.name).toSet(),
    );
    final categoryBreakdown = <ExpenseCategory, double>{};
    for (final entry in splitTotals.entries) {
      final category = ExpenseCategory.values.firstWhere(
        (e) => e.name == entry.key,
        orElse: () => ExpenseCategory.other,
      );
      categoryBreakdown[category] =
          (categoryBreakdown[category] ?? 0) + entry.value;
    }

    // Calculate net worth
    final totalAssets = totalSavings + totalInvestments;
    final netWorth = totalAssets + totalDebtOwedToYou - totalDebtOwed;

    // 6-month chart data — 2 queries (not 12) covering the full range,
    // then aggregate in Dart.
    final monthlyData = await _getMonthlyIncomeExpenseData(entityId);

    return DashboardData(
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netWorth: netWorth,
      totalSavings: totalSavings,
      totalInvestments: totalInvestments,
      totalDebtOwed: totalDebtOwed,
      totalDebtOwedToYou: totalDebtOwedToYou,
      recentTransactions: recentTransactions,
      categoryBreakdown: categoryBreakdown,
      monthlyIncomeExpenseData: monthlyData,
      cashFlow: totalIncome - totalExpenses,
      savingsRate: totalIncome > 0
          ? ((totalIncome - totalExpenses) / totalIncome * 100)
          : 0,
    );
  }

  // --- Parallel query helpers ---

  Future<List> _queryIncomes(AppDatabase db, DateTime startDate,
      DateTime endDate, int? entityId) async {
    final q = db.select(db.incomes)
      ..where((tbl) =>
          tbl.dateEarned
              .isBiggerThanValue(startDate.subtract(const Duration(days: 1))) &
          tbl.dateEarned
              .isSmallerThanValue(endDate.add(const Duration(days: 1))) &
          tbl.status.equals(IncomeStatus.received.name) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _queryExpenses(AppDatabase db, DateTime startDate,
      DateTime endDate, int? entityId) async {
    final q = db.select(db.expenses)
      ..where((tbl) =>
          tbl.dateSpent
              .isBiggerThanValue(startDate.subtract(const Duration(days: 1))) &
          tbl.dateSpent
              .isSmallerThanValue(endDate.add(const Duration(days: 1))) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _queryInvestments(AppDatabase db, int? entityId) async {
    final q = db.select(db.investments)
      ..where((tbl) =>
          tbl.status.equals(InvestmentStatus.active.name) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _querySavings(AppDatabase db, int? entityId) async {
    final q = db.select(db.savingsAccounts)
      ..where((tbl) =>
          tbl.isActive.equals(true) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _queryCreditors(AppDatabase db, int? entityId) async {
    final q = db.select(db.creditors)
      ..where((tbl) =>
          tbl.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _queryDebtors(AppDatabase db, int? entityId) async {
    final q = db.select(db.debtors)
      ..where((tbl) =>
          tbl.status.equals(DebtStatus.active.name) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));
    return q.get();
  }

  Future<List> _queryRecentIncomes(AppDatabase db, int? entityId) async {
    final q = db.select(db.incomes)
      ..where((tbl) => (entityId == null
          ? tbl.entityId.isNull()
          : tbl.entityId.equals(entityId)))
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.dateEarned)])
      ..limit(10);
    return q.get();
  }

  Future<List> _queryRecentExpenses(AppDatabase db, int? entityId) async {
    final q = db.select(db.expenses)
      ..where((tbl) => (entityId == null
          ? tbl.entityId.isNull()
          : tbl.entityId.equals(entityId)))
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.dateSpent)])
      ..limit(10);
    return q.get();
  }

  /// 6-month income vs expense chart data.
  /// Uses 2 queries covering the full 6-month range instead of 12
  /// individual per-month queries.
  Future<List<MonthlyData>> _getMonthlyIncomeExpenseData(int? entityId) async {
    final db = DriftService.instance;
    final now = DateTime.now();
    final sixMonthsAgo = DateTime(now.year, now.month - 5, 1);

    // Two queries covering the full range — parallel
    final incomeQ = db.select(db.incomes)
      ..where((tbl) =>
          tbl.dateEarned.isBiggerThanValue(
              sixMonthsAgo.subtract(const Duration(days: 1))) &
          tbl.status.equals(IncomeStatus.received.name) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));

    final expenseQ = db.select(db.expenses)
      ..where((tbl) =>
          tbl.dateSpent.isBiggerThanValue(
              sixMonthsAgo.subtract(const Duration(days: 1))) &
          (entityId == null
              ? tbl.entityId.isNull()
              : tbl.entityId.equals(entityId)));

    late final List incomes;
    late final List expenses;
    await Future.wait([
      incomeQ.get().then((v) => incomes = v),
      expenseQ.get().then((v) => expenses = v),
    ]);

    // Aggregate in Dart by month
    final data = <MonthlyData>[];
    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(now.year, now.month - i + 1, 1);

      final monthIncome = incomes
          .where((item) =>
              item.dateEarned
                  .isAfter(month.subtract(const Duration(days: 1))) &&
              item.dateEarned.isBefore(nextMonth))
          .fold<double>(0, (sum, item) => sum + _baseAmount(item));

      final monthExpense = expenses
          .where((item) =>
              item.dateSpent.isAfter(month.subtract(const Duration(days: 1))) &&
              item.dateSpent.isBefore(nextMonth))
          .fold<double>(0, (sum, item) => sum + _baseAmount(item));

      data.add(MonthlyData(
        month: AppDateUtils.formatMonthYear(month),
        income: monthIncome,
        expense: monthExpense,
      ));
    }

    return data;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetchDashboardData);
  }
}

@riverpod
List<MonthlyData> monthlyIncomeExpenseData(MonthlyIncomeExpenseDataRef ref) {
  final dashboardData = ref.watch(dashboardNotifierProvider);
  return dashboardData.value?.monthlyIncomeExpenseData ?? [];
}

@riverpod
double netWorth(NetWorthRef ref) {
  final dashboardData = ref.watch(dashboardNotifierProvider);
  return dashboardData.value?.netWorth ?? 0;
}

@riverpod
double cashFlow(CashFlowRef ref) {
  final dashboardData = ref.watch(dashboardNotifierProvider);
  return dashboardData.value?.cashFlow ?? 0;
}

// Data models
class DashboardData {
  final double totalIncome;
  final double totalExpenses;
  final double netWorth;
  final double totalSavings;
  final double totalInvestments;
  final double totalDebtOwed;
  final double totalDebtOwedToYou;
  final List<dynamic> recentTransactions;
  final Map<ExpenseCategory, double> categoryBreakdown;
  final List<MonthlyData> monthlyIncomeExpenseData;
  final double cashFlow;
  final double savingsRate;

  const DashboardData({
    required this.totalIncome,
    required this.totalExpenses,
    required this.netWorth,
    required this.totalSavings,
    required this.totalInvestments,
    required this.totalDebtOwed,
    required this.totalDebtOwedToYou,
    required this.recentTransactions,
    required this.categoryBreakdown,
    required this.monthlyIncomeExpenseData,
    required this.cashFlow,
    required this.savingsRate,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DashboardData &&
        other.totalIncome == totalIncome &&
        other.totalExpenses == totalExpenses &&
        other.netWorth == netWorth;
  }

  @override
  int get hashCode =>
      totalIncome.hashCode ^ totalExpenses.hashCode ^ netWorth.hashCode;
}

class MonthlyData {
  final String month;
  final double income;
  final double expense;

  const MonthlyData({
    required this.month,
    required this.income,
    required this.expense,
  });
}
