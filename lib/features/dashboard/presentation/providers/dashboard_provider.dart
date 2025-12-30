import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/date_utils.dart';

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

  const UnifiedTransaction({
    required this.id,
    required this.date,
    required this.amount,
    required this.description,
    required this.type,
    this.category,
    required this.entityTable,
  });
}

@riverpod
class DashboardNotifier extends _$DashboardNotifier {
  @override
  FutureOr<DashboardData> build() async {
    return await _fetchDashboardData();
  }

  Future<DashboardData> _fetchDashboardData() async {
    final db = DriftService.instance;

    // Get current month date range
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

    // Total income this month
    final incomeQuery = db.select(db.incomes)
      ..where((tbl) => tbl.dateEarned.isBiggerThanValue(startOfMonth.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateEarned.isSmallerThanValue(endOfMonth.add(const Duration(days: 1))))
      ..where((tbl) => tbl.status.equals(IncomeStatus.received.name));

    final incomeList = await incomeQuery.get();
    final totalIncome = incomeList.fold<double>(0, (sum, item) => sum + item.amount);

    // Total expenses this month
    final expenseQuery = db.select(db.expenses)
      ..where((tbl) => tbl.dateSpent.isBiggerThanValue(startOfMonth.subtract(const Duration(days: 1))))
      ..where((tbl) => tbl.dateSpent.isSmallerThanValue(endOfMonth.add(const Duration(days: 1))));

    final expenseList = await expenseQuery.get();
    final totalExpenses = expenseList.fold<double>(0, (sum, item) => sum + item.amount);

    // Total investments
    final investmentQuery = db.select(db.investments)
      ..where((tbl) => tbl.status.equals(InvestmentStatus.active.name));

    final investmentList = await investmentQuery.get();
    final totalInvestments = investmentList.fold<double>(0, (sum, item) => sum + item.currentValue);

    // Total savings
    final savingsQuery = db.select(db.savingsAccounts)
      ..where((tbl) => tbl.isActive.equals(true));

    final savingsList = await savingsQuery.get();
    final totalSavings = savingsList.fold<double>(0, (sum, item) => sum + item.currentBalance);

    // Total debt owed (creditors)
    final creditorQuery = db.select(db.creditors)
      ..where((tbl) => tbl.status.equals(DebtStatus.active.name));

    final creditors = await creditorQuery.get();
    final totalDebtOwed = creditors.fold<double>(0, (sum, item) => sum + (item.amountOwed - item.amountPaid));

    // Total owed to user (debtors)
    final debtorQuery = db.select(db.debtors)
      ..where((tbl) => tbl.status.equals(DebtStatus.active.name));

    final debtors = await debtorQuery.get();
    final totalDebtOwedToYou = debtors.fold<double>(0, (sum, item) => sum + (item.amountOwed - item.amountRepaid));

    // Recent transactions - combine incomes and expenses
    final recentIncomes = await (db.select(db.incomes)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.dateEarned)])
      ..limit(10)
    ).get();

    final recentExpenses = await (db.select(db.expenses)
      ..orderBy([(tbl) => OrderingTerm.desc(tbl.dateSpent)])
      ..limit(10)
    ).get();

    // Convert to unified transactions
    final unifiedTransactions = <UnifiedTransaction>[];
    for (final income in recentIncomes) {
      unifiedTransactions.add(UnifiedTransaction(
        id: income.id,
        date: income.dateEarned,
        amount: income.amount,
        description: income.description,
        type: 'income',
        category: income.type,
        entityTable: 'incomes',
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
      ));
    }

    // Sort by date (most recent first) and take top 10
    unifiedTransactions.sort((a, b) => b.date.compareTo(a.date));
    final recentTransactions = unifiedTransactions.take(10).toList();

    // Expense breakdown by category
    final categoryBreakdown = <ExpenseCategory, double>{};
    for (final expense in expenseList) {
      final category = ExpenseCategory.values.firstWhere(
        (e) => e.name == expense.category,
        orElse: () => ExpenseCategory.other,
      );
      categoryBreakdown[category] = (categoryBreakdown[category] ?? 0) + expense.amount;
    }

    // Calculate net worth
    final totalAssets = totalSavings + totalInvestments;
    final netWorth = totalAssets + totalDebtOwedToYou - totalDebtOwed;

    // Get income vs expense data for last 6 months
    final monthlyData = await _getMonthlyIncomeExpenseData();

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
      savingsRate: totalIncome > 0 ? ((totalIncome - totalExpenses) / totalIncome * 100) : 0,
    );
  }

  Future<List<MonthlyData>> _getMonthlyIncomeExpenseData() async {
    final db = DriftService.instance;
    final now = DateTime.now();
    final data = <MonthlyData>[];

    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final startOfMonth = month;
      final endOfMonth = DateTime(month.year, month.month + 1, 0, 23, 59, 59);

      final monthIncomeQuery = db.select(db.incomes)
        ..where((tbl) => tbl.dateEarned.isBiggerThanValue(startOfMonth.subtract(const Duration(days: 1))))
        ..where((tbl) => tbl.dateEarned.isSmallerThanValue(endOfMonth.add(const Duration(days: 1))))
        ..where((tbl) => tbl.status.equals(IncomeStatus.received.name));

      final monthIncomeList = await monthIncomeQuery.get();
      final monthIncome = monthIncomeList.fold<double>(0, (sum, item) => sum + item.amount);

      final monthExpenseQuery = db.select(db.expenses)
        ..where((tbl) => tbl.dateSpent.isBiggerThanValue(startOfMonth.subtract(const Duration(days: 1))))
        ..where((tbl) => tbl.dateSpent.isSmallerThanValue(endOfMonth.add(const Duration(days: 1))));

      final monthExpenseList = await monthExpenseQuery.get();
      final monthExpense = monthExpenseList.fold<double>(0, (sum, item) => sum + item.amount);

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
    state = await AsyncValue.guard(() async {
      return await _fetchDashboardData();
    });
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
