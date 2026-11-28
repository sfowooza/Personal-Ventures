import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:drift/drift.dart';
import '../../../../services/database/drift_service.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/state/entity_context_provider.dart';
import '../../../../services/splits/split_allocation_service.dart';

part 'monthly_reports_provider.g.dart';

/// Monthly summary data model
class MonthlySummary {
  final int year;
  final int month;
  final String monthLabel;
  final double totalIncome;
  final double totalExpenses;
  final double netCashFlow;
  final double savingsAmount;
  final double investmentValue;
  final int transactionCount;
  final double debtOwed;
  final double debtOwedToYou;
  final List<ExpenseBreakdownItem> expenseBreakdown;
  final List<IncomeBreakdownItem> incomeBreakdown;

  const MonthlySummary({
    required this.year,
    required this.month,
    required this.monthLabel,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netCashFlow,
    required this.savingsAmount,
    required this.investmentValue,
    required this.transactionCount,
    required this.debtOwed,
    required this.debtOwedToYou,
    required this.expenseBreakdown,
    required this.incomeBreakdown,
  });

  double get savingsRate =>
      totalIncome > 0 ? ((totalIncome - totalExpenses) / totalIncome * 100) : 0;
}

/// Expense breakdown item
class ExpenseBreakdownItem {
  final String category;
  final double amount;
  final double percentage;

  const ExpenseBreakdownItem({
    required this.category,
    required this.amount,
    required this.percentage,
  });
}

/// Income breakdown item
class IncomeBreakdownItem {
  final String type;
  final double amount;
  final double percentage;

  const IncomeBreakdownItem({
    required this.type,
    required this.amount,
    required this.percentage,
  });
}

/// Report range filter
enum ReportRange {
  last3Months,
  last6Months,
  last12Months,
  yearToDate,
  allTime,
}

extension ReportRangeExtension on ReportRange {
  String get label {
    switch (this) {
      case ReportRange.last3Months:
        return 'Last 3 Months';
      case ReportRange.last6Months:
        return 'Last 6 Months';
      case ReportRange.last12Months:
        return 'Last 12 Months';
      case ReportRange.yearToDate:
        return 'Year to Date';
      case ReportRange.allTime:
        return 'All Time';
    }
  }
}

@riverpod
class MonthlyReportsNotifier extends _$MonthlyReportsNotifier {
  ReportRange _selectedRange = ReportRange.last6Months;

  ReportRange get selectedRange => _selectedRange;

  @override
  Future<MonthlyReportsData> build() async {
    // Reports use the same entity scope as the dashboard, so business rows
    // can never leak into personal totals (or vice versa).
    ref.watch(entityContextProvider);
    // A split edit must refresh the report's category breakdown too.
    ref.watch(transactionSplitsProvider);
    return await _fetchReportsData();
  }

  void setRange(ReportRange range) {
    if (_selectedRange != range) {
      _selectedRange = range;
      ref.invalidateSelf();
    }
  }

  /// Base-currency value stored at write time. Legacy rows have no
  /// [baseAmount] and their [amount] is already UGX.
  static double _baseAmount(dynamic item) =>
      (item.baseAmount as double?) ?? (item.amount as double);

  Future<MonthlyReportsData> _fetchReportsData() async {
    final db = DriftService.instance;
    final now = DateTime.now();
    final entityId = ref.read(entityContextProvider);
    final splitRows = ref.read(transactionSplitsProvider).value ??
        const <TransactionSplitData>[];

    // Determine date range based on selection
    DateTime startDate;
    int monthsToInclude = 0;

    switch (_selectedRange) {
      case ReportRange.last3Months:
        startDate = DateTime(now.year, now.month - 2, 1);
        monthsToInclude = 3;
        break;
      case ReportRange.last6Months:
        startDate = DateTime(now.year, now.month - 5, 1);
        monthsToInclude = 6;
        break;
      case ReportRange.last12Months:
        startDate = DateTime(now.year, now.month - 11, 1);
        monthsToInclude = 12;
        break;
      case ReportRange.yearToDate:
        startDate = DateTime(now.year, 1, 1);
        monthsToInclude = now.month;
        break;
      case ReportRange.allTime:
        // Get earliest transaction date
        final earliestIncome = await (db.select(db.incomes)
              ..where((tbl) => entityId == null
                  ? tbl.entityId.isNull()
                  : tbl.entityId.equals(entityId))
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.dateEarned)])
              ..limit(1))
            .get();

        final earliestExpense = await (db.select(db.expenses)
              ..where((tbl) => entityId == null
                  ? tbl.entityId.isNull()
                  : tbl.entityId.equals(entityId))
              ..orderBy([(tbl) => OrderingTerm.asc(tbl.dateSpent)])
              ..limit(1))
            .get();

        if (earliestIncome.isEmpty && earliestExpense.isEmpty) {
          startDate = DateTime(now.year, now.month, 1);
        } else if (earliestIncome.isEmpty) {
          startDate = DateTime(
            earliestExpense.first.dateSpent.year,
            earliestExpense.first.dateSpent.month,
            1,
          );
        } else if (earliestExpense.isEmpty) {
          startDate = DateTime(
            earliestIncome.first.dateEarned.year,
            earliestIncome.first.dateEarned.month,
            1,
          );
        } else {
          final earliestDate = earliestIncome.first.dateEarned.isBefore(
            earliestExpense.first.dateSpent,
          )
              ? earliestIncome.first.dateEarned
              : earliestExpense.first.dateSpent;
          startDate = DateTime(earliestDate.year, earliestDate.month, 1);
        }

        // Calculate months from start to now
        monthsToInclude = (now.year * 12 + now.month) -
            (startDate.year * 12 + startDate.month) +
            1;
        break;
    }

    final summaries = <MonthlySummary>[];

    // Generate list of months to include
    final months = List.generate(
      monthsToInclude,
      (index) => DateTime(startDate.year, startDate.month + index, 1),
    );

    // Get data for each month
    for (final monthStart in months) {
      final monthEnd =
          DateTime(monthStart.year, monthStart.month + 1, 0, 23, 59, 59);

      // Get income for this month
      final incomeQuery = db.select(db.incomes)
        ..where((tbl) => tbl.dateEarned
            .isBiggerThanValue(monthStart.subtract(const Duration(days: 1))))
        ..where((tbl) => tbl.dateEarned
            .isSmallerThanValue(monthEnd.add(const Duration(days: 1))))
        ..where((tbl) => tbl.status.equals(IncomeStatus.received.name))
        ..where((tbl) => entityId == null
            ? tbl.entityId.isNull()
            : tbl.entityId.equals(entityId));

      final incomeList = await incomeQuery.get();
      final totalIncome =
          incomeList.fold<double>(0, (sum, item) => sum + _baseAmount(item));

      // Get expenses for this month
      final expenseQuery = db.select(db.expenses)
        ..where((tbl) => tbl.dateSpent
            .isBiggerThanValue(monthStart.subtract(const Duration(days: 1))))
        ..where((tbl) => tbl.dateSpent
            .isSmallerThanValue(monthEnd.add(const Duration(days: 1))))
        ..where((tbl) => entityId == null
            ? tbl.entityId.isNull()
            : tbl.entityId.equals(entityId));

      final expenseList = await expenseQuery.get();
      final totalExpenses =
          expenseList.fold<double>(0, (sum, item) => sum + _baseAmount(item));

      // Calculate expense breakdown by category. Split payments are shared
      // across their split categories; unsplit ones keep their own category.
      final expenseBreakdownMap = SplitAllocationService.computeCategoryTotals(
        expenseList.map(SplitAllocationService.fromExpenseData),
        splitRows.map(SplitAllocationService.fromSplitData),
        (amount, _) => amount,
        knownCategories: ExpenseCategory.values.map((e) => e.name).toSet(),
      );

      final expenseBreakdown = expenseBreakdownMap.entries.map((entry) {
        // Same unknown -> other fold as the dashboard breakdown, so a legacy
        // or malformed category never creates a phantom report bucket.
        final category = ExpenseCategory.values.firstWhere(
          (e) => e.name == entry.key,
          orElse: () => ExpenseCategory.other,
        );
        return ExpenseBreakdownItem(
          category: category.name,
          amount: entry.value,
          percentage:
              totalExpenses > 0 ? (entry.value / totalExpenses * 100) : 0,
        );
      }).toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

      // Calculate income breakdown by type
      final incomeBreakdownMap = <String, double>{};
      for (final income in incomeList) {
        incomeBreakdownMap[income.type] =
            (incomeBreakdownMap[income.type] ?? 0) + _baseAmount(income);
      }

      final incomeBreakdown = incomeBreakdownMap.entries.map((entry) {
        return IncomeBreakdownItem(
          type: entry.key,
          amount: entry.value,
          percentage: totalIncome > 0 ? (entry.value / totalIncome * 100) : 0,
        );
      }).toList()
        ..sort((a, b) => b.amount.compareTo(a.amount));

      // Get savings at end of month (current balance as snapshot)
      final savingsQuery = db.select(db.savingsAccounts)
        ..where((tbl) =>
            tbl.isActive.equals(true) &
            (entityId == null
                ? tbl.entityId.isNull()
                : tbl.entityId.equals(entityId)));

      final savingsList = await savingsQuery.get();
      final savingsAmount =
          savingsList.fold<double>(0, (sum, item) => sum + item.currentBalance);

      // Get active investments
      final investmentQuery = db.select(db.investments)
        ..where((tbl) =>
            tbl.status.equals(InvestmentStatus.active.name) &
            (entityId == null
                ? tbl.entityId.isNull()
                : tbl.entityId.equals(entityId)));

      final investmentList = await investmentQuery.get();
      final investmentValue = investmentList.fold<double>(
          0, (sum, item) => sum + item.currentValue);

      // Get debt data (active debts)
      final creditorQuery = db.select(db.creditors)
        ..where((tbl) =>
            tbl.status.equals(DebtStatus.active.name) &
            (entityId == null
                ? tbl.entityId.isNull()
                : tbl.entityId.equals(entityId)));

      final creditors = await creditorQuery.get();
      final debtOwed = creditors.fold<double>(
          0, (sum, item) => sum + (item.amountOwed - item.amountPaid));

      final debtorQuery = db.select(db.debtors)
        ..where((tbl) =>
            tbl.status.equals(DebtStatus.active.name) &
            (entityId == null
                ? tbl.entityId.isNull()
                : tbl.entityId.equals(entityId)));

      final debtors = await debtorQuery.get();
      final debtOwedToYou = debtors.fold<double>(
          0, (sum, item) => sum + (item.amountOwed - item.amountRepaid));

      summaries.add(MonthlySummary(
        year: monthStart.year,
        month: monthStart.month,
        monthLabel: AppDateUtils.formatMonthYear(monthStart),
        totalIncome: totalIncome,
        totalExpenses: totalExpenses,
        netCashFlow: totalIncome - totalExpenses,
        savingsAmount: savingsAmount,
        investmentValue: investmentValue,
        transactionCount: incomeList.length + expenseList.length,
        debtOwed: debtOwed,
        debtOwedToYou: debtOwedToYou,
        expenseBreakdown: expenseBreakdown,
        incomeBreakdown: incomeBreakdown,
      ));
    }

    // Calculate totals across all months in range
    final totalIncome =
        summaries.fold<double>(0, (sum, s) => sum + s.totalIncome);
    final totalExpenses =
        summaries.fold<double>(0, (sum, s) => sum + s.totalExpenses);
    final avgMonthlyIncome =
        summaries.isNotEmpty ? totalIncome / summaries.length.toDouble() : 0.0;
    final avgMonthlyExpenses = summaries.isNotEmpty
        ? totalExpenses / summaries.length.toDouble()
        : 0.0;
    final avgSavingsRate = summaries.isNotEmpty
        ? summaries.fold<double>(0, (sum, s) => sum + s.savingsRate) /
            summaries.length.toDouble()
        : 0.0;

    // Find best and worst months
    MonthlySummary? bestMonth;
    MonthlySummary? worstMonth;
    double highestNetCashFlow = double.negativeInfinity;
    double lowestNetCashFlow = double.infinity;

    for (final summary in summaries) {
      if (summary.netCashFlow > highestNetCashFlow) {
        highestNetCashFlow = summary.netCashFlow;
        bestMonth = summary;
      }
      if (summary.netCashFlow < lowestNetCashFlow) {
        lowestNetCashFlow = summary.netCashFlow;
        worstMonth = summary;
      }
    }

    return MonthlyReportsData(
      summaries: summaries,
      selectedRange: _selectedRange,
      totalIncome: totalIncome,
      totalExpenses: totalExpenses,
      netCashFlow: totalIncome - totalExpenses,
      avgMonthlyIncome: avgMonthlyIncome,
      avgMonthlyExpenses: avgMonthlyExpenses,
      avgSavingsRate: avgSavingsRate,
      bestMonth: bestMonth,
      worstMonth: worstMonth,
    );
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetchReportsData);
  }
}

@riverpod
ReportRange currentReportRange(CurrentReportRangeRef ref) {
  return ref.watch(monthlyReportsNotifierProvider.notifier).selectedRange;
}

// Data models
class MonthlyReportsData {
  final List<MonthlySummary> summaries;
  final ReportRange selectedRange;
  final double totalIncome;
  final double totalExpenses;
  final double netCashFlow;
  final double avgMonthlyIncome;
  final double avgMonthlyExpenses;
  final double avgSavingsRate;
  final MonthlySummary? bestMonth;
  final MonthlySummary? worstMonth;

  const MonthlyReportsData({
    required this.summaries,
    required this.selectedRange,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netCashFlow,
    required this.avgMonthlyIncome,
    required this.avgMonthlyExpenses,
    required this.avgSavingsRate,
    this.bestMonth,
    this.worstMonth,
  });

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MonthlyReportsData &&
        other.selectedRange == selectedRange &&
        other.summaries.length == summaries.length;
  }

  @override
  int get hashCode => selectedRange.hashCode ^ summaries.length.hashCode;
}
