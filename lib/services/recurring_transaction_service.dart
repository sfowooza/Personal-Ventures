import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import './database/drift_service.dart';

class RecurringTransactionService {
  static Future<int> processRecurringTransactions() async {
    int createdCount = 0;
    final db = DriftService.instance;
    final now = DateTime.now();

    try {
      createdCount += await _processRecurringIncomes(db, now);
      createdCount += await _processRecurringExpenses(db, now);

      if (createdCount > 0) {
        debugPrint(
            'RecurringTransactionService: Created $createdCount recurring transactions');
      }
    } catch (e) {
      debugPrint('RecurringTransactionService error: $e');
    }

    return createdCount;
  }

  static Future<int> _processRecurringIncomes(
      AppDatabase db, DateTime now) async {
    int createdCount = 0;

    final recurringIncomes = await (db.select(db.incomes)
          ..where((t) => t.isRecurring.equals(true)))
        .get();

    for (final income in recurringIncomes) {
      if (await _shouldCreateRecurringIncome(db, income, now)) {
        await _createRecurringIncome(db, income, now);
        createdCount++;
      }
    }

    return createdCount;
  }

  static Future<int> _processRecurringExpenses(
      AppDatabase db, DateTime now) async {
    int createdCount = 0;

    final recurringExpenses = await (db.select(db.expenses)
          ..where((t) => t.isRecurring.equals(true)))
        .get();

    for (final expense in recurringExpenses) {
      if (await _shouldCreateRecurringExpense(db, expense, now)) {
        await _createRecurringExpense(db, expense, now);
        createdCount++;
      }
    }

    return createdCount;
  }

  static Future<bool> _shouldCreateRecurringIncome(
    AppDatabase db,
    IncomeData income,
    DateTime now,
  ) async {
    final frequency = income.recurringFrequency ?? 'monthly';
    final dayOfMonth = income.recurringDay ?? income.dateEarned.day;

    DateTime nextDueDate;
    switch (frequency.toLowerCase()) {
      case 'weekly':
        nextDueDate = _getNextWeeklyDate(income.dateEarned, now);
        break;
      case 'yearly':
        nextDueDate = _getNextYearlyDate(income.dateEarned, now, dayOfMonth);
        break;
      case 'monthly':
      default:
        nextDueDate = _getNextMonthlyDate(income.dateEarned, now, dayOfMonth);
        break;
    }

    if (nextDueDate.isAfter(now)) return false;

    final startOfDueDate =
        DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    final endOfDueDate = DateTime(
        nextDueDate.year, nextDueDate.month, nextDueDate.day, 23, 59, 59);

    final existingCount = await (db.select(db.incomes)
          ..where((t) =>
              t.description.equals(income.description) &
              t.dateEarned.isBiggerOrEqualValue(startOfDueDate) &
              t.dateEarned.isSmallerOrEqualValue(endOfDueDate) &
              t.amount.equals(income.amount)))
        .get()
        .then((list) => list.length);

    return existingCount == 0;
  }

  static Future<bool> _shouldCreateRecurringExpense(
    AppDatabase db,
    ExpenseData expense,
    DateTime now,
  ) async {
    final frequency = expense.recurringFrequency ?? 'monthly';
    final dayOfMonth = expense.recurringDay ?? expense.dateSpent.day;

    DateTime nextDueDate;
    switch (frequency.toLowerCase()) {
      case 'weekly':
        nextDueDate = _getNextWeeklyDate(expense.dateSpent, now);
        break;
      case 'yearly':
        nextDueDate = _getNextYearlyDate(expense.dateSpent, now, dayOfMonth);
        break;
      case 'monthly':
      default:
        nextDueDate = _getNextMonthlyDate(expense.dateSpent, now, dayOfMonth);
        break;
    }

    if (nextDueDate.isAfter(now)) return false;

    final startOfDueDate =
        DateTime(nextDueDate.year, nextDueDate.month, nextDueDate.day);
    final endOfDueDate = DateTime(
        nextDueDate.year, nextDueDate.month, nextDueDate.day, 23, 59, 59);

    final existingCount = await (db.select(db.expenses)
          ..where((t) =>
              t.description.equals(expense.description) &
              t.dateSpent.isBiggerOrEqualValue(startOfDueDate) &
              t.dateSpent.isSmallerOrEqualValue(endOfDueDate) &
              t.amount.equals(expense.amount)))
        .get()
        .then((list) => list.length);

    return existingCount == 0;
  }

  static Future<void> _createRecurringIncome(
      AppDatabase db, IncomeData income, DateTime now) async {
    await db.into(db.incomes).insert(
          IncomesCompanion.insert(
            dateEarned: now,
            amount: income.amount,
            baseAmount: Value(income.baseAmount ?? income.amount),
            currencyCode: Value(income.currencyCode ?? 'UGX'),
            description: income.description,
            type: income.type,
            status: 'pending',
            medium: income.medium,
            incomeStreamName: income.incomeStreamName != null
                ? Value(income.incomeStreamName)
                : const Value.absent(),
            accountReference: income.accountReference != null
                ? Value(income.accountReference)
                : const Value.absent(),
            transactionReference: income.transactionReference != null
                ? Value(income.transactionReference)
                : const Value.absent(),
            notes: income.notes != null
                ? Value('${income.notes} (Auto-generated recurring)')
                : const Value.absent(),
            tags: income.tags,
            isRecurring: income.isRecurring,
            recurringDay: income.recurringDay != null
                ? Value(income.recurringDay)
                : const Value.absent(),
            recurringFrequency: income.recurringFrequency != null
                ? Value(income.recurringFrequency)
                : const Value.absent(),
            receiptPaths: income.receiptPaths,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  static Future<void> _createRecurringExpense(
      AppDatabase db, ExpenseData expense, DateTime now) async {
    await db.into(db.expenses).insert(
          ExpensesCompanion.insert(
            dateSpent: now,
            amount: expense.amount,
            baseAmount: Value(expense.baseAmount ?? expense.amount),
            currencyCode: Value(expense.currencyCode ?? 'UGX'),
            description: expense.description,
            category: expense.category,
            subcategory: expense.subcategory != null
                ? Value(expense.subcategory)
                : const Value.absent(),
            method: expense.method,
            vendor: expense.vendor != null
                ? Value(expense.vendor)
                : const Value.absent(),
            location: expense.location != null
                ? Value(expense.location)
                : const Value.absent(),
            notes: expense.notes != null
                ? Value('${expense.notes} (Auto-generated recurring)')
                : const Value.absent(),
            tags: expense.tags,
            isPlanned: expense.isPlanned,
            isRecurring: expense.isRecurring,
            recurringDay: expense.recurringDay != null
                ? Value(expense.recurringDay)
                : const Value.absent(),
            recurringFrequency: expense.recurringFrequency != null
                ? Value(expense.recurringFrequency)
                : const Value.absent(),
            receiptPaths: expense.receiptPaths,
            createdAt: now,
            updatedAt: now,
          ),
        );
  }

  static DateTime _getNextMonthlyDate(
      DateTime original, DateTime now, int dayOfMonth) {
    int year = now.year;
    int month = now.month;

    DateTime candidate =
        DateTime(year, month, dayOfMonth.clamp(1, _daysInMonth(year, month)));

    if (candidate.isBefore(now) || candidate.isAtSameMomentAs(now)) {
      month++;
      if (month > 12) {
        month = 1;
        year++;
      }
      candidate =
          DateTime(year, month, dayOfMonth.clamp(1, _daysInMonth(year, month)));
    }

    return candidate;
  }

  static DateTime _getNextWeeklyDate(DateTime original, DateTime now) {
    int daysSinceOriginal = now.difference(original).inDays;
    int weeksSinceOriginal = daysSinceOriginal ~/ 7;
    DateTime nextDate =
        original.add(Duration(days: (weeksSinceOriginal + 1) * 7));

    if (nextDate.isBefore(now) || nextDate.isAtSameMomentAs(now)) {
      nextDate = nextDate.add(const Duration(days: 7));
    }

    return nextDate;
  }

  static DateTime _getNextYearlyDate(
      DateTime original, DateTime now, int dayOfMonth) {
    int year = now.year;
    DateTime candidate = DateTime(year, original.month,
        dayOfMonth.clamp(1, _daysInMonth(year, original.month)));

    if (candidate.isBefore(now) || candidate.isAtSameMomentAs(now)) {
      year++;
      candidate = DateTime(year, original.month,
          dayOfMonth.clamp(1, _daysInMonth(year, original.month)));
    }

    return candidate;
  }

  static int _daysInMonth(int year, int month) {
    if (month == 12) {
      return DateTime(year + 1, 1, 0).day;
    }
    return DateTime(year, month + 1, 0).day;
  }
}
