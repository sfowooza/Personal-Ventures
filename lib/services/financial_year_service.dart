import 'dart:convert';
import 'dart:typed_data';
import 'package:drift/drift.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'database/drift_service.dart';
import 'database/financial_years_table.dart';

/// Service for managing financial years
/// Handles creating, closing, and archiving financial years
class FinancialYearService {
  static const _secureStorage = FlutterSecureStorage();
  static const _encryptionKeyPrefix = 'fy_encryption_key_';

  /// Get or create encryption key for a specific financial year
  static Future<enc.Key> _getEncryptionKey(int yearId) async {
    final keyString =
        await _secureStorage.read(key: '$_encryptionKeyPrefix$yearId');

    if (keyString != null) {
      // Decode and return existing key
      final keyBytes = base64Decode(keyString);
      return enc.Key(keyBytes);
    }

    // Generate new key
    final keyBytes = enc.Key.fromSecureRandom(32).bytes;
    await _secureStorage.write(
      key: '$_encryptionKeyPrefix$yearId',
      value: base64Encode(keyBytes),
    );
    return enc.Key(keyBytes);
  }

  /// Encrypt data using AES-256
  static String _encryptData(String data, enc.Key key) {
    final iv = enc.IV.fromSecureRandom(16);
    final encryptor = enc.Encrypter(enc.AES(key));
    final encrypted = encryptor.encrypt(data, iv: iv);

    // Return IV + encrypted data for decryption later
    return base64Encode(iv.bytes + encrypted.bytes);
  }

  /// Decrypt data
  static String _decryptData(String encryptedData, enc.Key key) {
    final combined = base64Decode(encryptedData);

    // Extract IV (first 16 bytes)
    final iv = enc.IV(combined.sublist(0, 16));

    // Extract actual encrypted data
    final encrypted = combined.sublist(16);

    final encryptor = enc.Encrypter(enc.AES(key));
    return encryptor.decrypt64(base64Encode(encrypted), iv: iv);
  }

  /// Generate checksum for data integrity
  static String _generateChecksum(String data) {
    final bytes = utf8.encode(data);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Get current active financial year
  static Future<FinancialYearData?> getActiveFinancialYear() async {
    final db = DriftService.instance;
    final results = await (db.select(db.financialYears)
          ..where((tbl) => tbl.status.equals(FinancialYearStatus.active.name))
          ..limit(1))
        .get();

    return results.isNotEmpty ? results.first : null;
  }

  /// Create a new financial year
  static Future<int> createFinancialYear({
    required String name,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = DriftService.instance;

    // Check if there's an active year, if so, prompt to close it first
    final activeYear = await getActiveFinancialYear();
    if (activeYear != null) {
      throw Exception(
        'Please close the active financial year "${activeYear.name}" before creating a new one.',
      );
    }

    // Validate dates
    if (endDate.isBefore(startDate)) {
      throw Exception('End date must be after start date');
    }

    // Check for overlapping years
    final overlapping = await (db.select(db.financialYears)
          ..where((tbl) =>
              tbl.status.equals(FinancialYearStatus.active.name) |
              tbl.status.equals(FinancialYearStatus.closed.name)))
        .get();

    for (final year in overlapping) {
      if (!(endDate.isBefore(year.startDate) ||
          startDate.isAfter(year.endDate))) {
        throw Exception(
            'Financial year dates overlap with existing year "${year.name}"');
      }
    }

    final now = DateTime.now();

    final id = await db.into(db.financialYears).insert(
          FinancialYearsCompanion.insert(
            name: name,
            startDate: startDate,
            endDate: endDate,
            status: FinancialYearStatus.active.name,
            description: Value(description),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  /// Close a financial year and archive all its data
  static Future<void> closeFinancialYear({
    required int yearId,
    String? closedBy,
    String? notes,
  }) async {
    final db = DriftService.instance;

    // Get the financial year
    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) {
      throw Exception('Financial year not found');
    }

    final year = years.first;
    if (year.status != FinancialYearStatus.active.name) {
      throw Exception('Only active financial years can be closed');
    }

    // Gather all data within the year's date range
    final archivedData = await _gatherYearData(year.startDate, year.endDate);

    // Calculate financial summary
    final totalIncome = archivedData.incomes.fold<double>(
        0,
        (sum, item) =>
            sum +
            ((item['baseAmount'] as num?)?.toDouble() ??
                (item['amount'] as num).toDouble()));
    final totalExpense = archivedData.expenses.fold<double>(
        0,
        (sum, item) =>
            sum +
            ((item['baseAmount'] as num?)?.toDouble() ??
                (item['amount'] as num).toDouble()));
    final netProfit = totalIncome - totalExpense;
    final transactionCount =
        archivedData.incomes.length + archivedData.expenses.length;

    // Get encryption key for this year
    final key = await _getEncryptionKey(yearId);

    // Encrypt the archived data
    final jsonData = jsonEncode(archivedData.toJson());
    final encryptedData = _encryptData(jsonData, key);
    final checksum = _generateChecksum(jsonData);

    final now = DateTime.now();

    // Update the financial year with closed status and encrypted data
    await db.update(db.financialYears).replace(
          FinancialYearData(
            id: year.id,
            name: year.name,
            description: year.description,
            startDate: year.startDate,
            endDate: year.endDate,
            status: FinancialYearStatus.closed.name,
            totalIncome: totalIncome,
            totalExpense: totalExpense,
            netProfit: netProfit,
            closedAt: now,
            closedBy: closedBy,
            notes: notes,
            encryptedData: encryptedData,
            dataChecksum: checksum,
            createdAt: year.createdAt,
            updatedAt: now,
          ),
        );

    // Optional: Delete the transaction data from main tables if desired
    // This keeps the main database lightweight with only active year data
    // await _deleteYearDataFromTables(year.startDate, year.endDate);
  }

  /// Gather all data within a date range
  static Future<ArchivedFinancialData> _gatherYearData(
    DateTime startDate,
    DateTime endDate,
  ) async {
    final db = DriftService.instance;

    // Get incomes within date range
    final incomes = await (db.select(db.incomes)
          ..where((tbl) =>
              tbl.dateEarned.isBiggerOrEqualValue(startDate) &
              tbl.dateEarned.isSmallerOrEqualValue(endDate)))
        .get();

    // Get expenses within date range
    final expenses = await (db.select(db.expenses)
          ..where((tbl) =>
              tbl.dateSpent.isBiggerOrEqualValue(startDate) &
              tbl.dateSpent.isSmallerOrEqualValue(endDate)))
        .get();

    // Get all active investments (snapshot at year end)
    final investments = await db.select(db.investments).get();

    // Get all active savings (snapshot at year end)
    final savings = await db.select(db.savingsAccounts).get();

    // Get all active creditors
    final creditors = await db.select(db.creditors).get();

    // Get all active debtors
    final debtors = await db.select(db.debtors).get();

    // Get budgets within date range
    final budgets = await (db.select(db.budgets)
          ..where((tbl) =>
              tbl.startDate.isBiggerOrEqualValue(startDate) &
              tbl.startDate.isSmallerOrEqualValue(endDate)))
        .get();

    return ArchivedFinancialData(
      yearName: '',
      startDate: startDate,
      endDate: endDate,
      incomes: incomes.map((e) => _incomeToJson(e)).toList(),
      expenses: expenses.map((e) => _expenseToJson(e)).toList(),
      investments: investments.map((e) => _investmentToJson(e)).toList(),
      savings: savings.map((e) => _savingsToJson(e)).toList(),
      creditors: creditors.map((e) => _creditorToJson(e)).toList(),
      debtors: debtors.map((e) => _debtorToJson(e)).toList(),
      budgets: budgets.map((e) => _budgetToJson(e)).toList(),
      archivedAt: DateTime.now(),
    );
  }

  /// Convert database models to JSON maps
  static Map<String, dynamic> _incomeToJson(IncomeData income) {
    return {
      'id': income.id,
      'dateEarned': income.dateEarned.toIso8601String(),
      'amount': income.amount,
      'baseAmount': income.baseAmount ?? income.amount,
      'currencyCode': income.currencyCode ?? 'UGX',
      'description': income.description,
      'type': income.type,
      'status': income.status,
      'medium': income.medium,
      'accountReference': income.accountReference,
      'transactionReference': income.transactionReference,
      'isRecurring': income.isRecurring,
      'notes': income.notes,
      'tags': income.tags,
      'createdAt': income.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _expenseToJson(ExpenseData expense) {
    return {
      'id': expense.id,
      'dateSpent': expense.dateSpent.toIso8601String(),
      'amount': expense.amount,
      'baseAmount': expense.baseAmount ?? expense.amount,
      'currencyCode': expense.currencyCode ?? 'UGX',
      'description': expense.description,
      'category': expense.category,
      'subcategory': expense.subcategory,
      'method': expense.method,
      'vendor': expense.vendor,
      'location': expense.location,
      'isPlanned': expense.isPlanned,
      'isRecurring': expense.isRecurring,
      'notes': expense.notes,
      'tags': expense.tags,
      'createdAt': expense.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _investmentToJson(InvestmentData investment) {
    return {
      'id': investment.id,
      'name': investment.name,
      'type': investment.type,
      'startDate': investment.startDate.toIso8601String(),
      'maturityDate': investment.maturityDate?.toIso8601String(),
      'initialInvestment': investment.initialInvestment,
      'currentValue': investment.currentValue,
      'expectedReturn': investment.expectedReturn,
      'riskLevel': investment.riskLevel,
      'status': investment.status,
      'institution': investment.institution,
      'accountNumber': investment.accountNumber,
      'interestRate': investment.interestRate,
      'notes': investment.notes,
      'createdAt': investment.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _savingsToJson(SavingsAccountData savings) {
    return {
      'id': savings.id,
      'accountName': savings.accountName,
      'type': savings.type,
      'accountNumber': savings.accountNumber,
      'institution': savings.institution,
      'currentBalance': savings.currentBalance,
      'targetAmount': savings.targetAmount,
      'interestRate': savings.interestRate,
      'openingDate': savings.openingDate.toIso8601String(),
      'maturityDate': savings.maturityDate?.toIso8601String(),
      'status': savings.status,
      'notes': savings.notes,
      'createdAt': savings.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _creditorToJson(CreditorData creditor) {
    return {
      'id': creditor.id,
      'name': creditor.name,
      'contactInfo': creditor.contactInfo,
      'description': creditor.description,
      'amountOwed': creditor.amountOwed,
      'amountPaid': creditor.amountPaid,
      'borrowDate': creditor.borrowDate.toIso8601String(),
      'dueDate': creditor.dueDate?.toIso8601String(),
      'interestRate': creditor.interestRate,
      'interestType': creditor.interestType,
      'status': creditor.status,
      'notes': creditor.notes,
      'createdAt': creditor.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _debtorToJson(DebtorData debtor) {
    return {
      'id': debtor.id,
      'name': debtor.name,
      'contactInfo': debtor.contactInfo,
      'collateral': debtor.collateral,
      'description': debtor.description,
      'amountOwed': debtor.amountOwed,
      'amountRepaid': debtor.amountRepaid,
      'lentDate': debtor.lentDate.toIso8601String(),
      'repaymentDate': debtor.repaymentDate?.toIso8601String(),
      'interestRate': debtor.interestRate,
      'status': debtor.status,
      'notes': debtor.notes,
      'createdAt': debtor.createdAt.toIso8601String(),
    };
  }

  static Map<String, dynamic> _budgetToJson(BudgetData budget) {
    return {
      'id': budget.id,
      'name': budget.name,
      'category': budget.category,
      'amount': budget.amount,
      'spent': budget.spent,
      'alertThreshold': budget.alertThreshold,
      'startDate': budget.startDate.toIso8601String(),
      'endDate': budget.endDate.toIso8601String(),
      'period': budget.period,
      'isActive': budget.isActive,
      'notes': budget.notes,
      'createdAt': budget.createdAt.toIso8601String(),
    };
  }

  /// Decrypt and retrieve archived financial year data
  static Future<ArchivedFinancialData?> getArchivedYearData(int yearId) async {
    final db = DriftService.instance;

    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) return null;
    final year = years.first;

    if (year.encryptedData == null) {
      throw Exception('No archived data found for this financial year');
    }

    // Get encryption key
    final key = await _getEncryptionKey(yearId);

    // Decrypt data
    try {
      final decryptedJson = _decryptData(year.encryptedData!, key);
      final jsonData = jsonDecode(decryptedJson) as Map<String, dynamic>;

      // Verify checksum if available
      if (year.dataChecksum != null) {
        final calculatedChecksum = _generateChecksum(decryptedJson);
        if (calculatedChecksum != year.dataChecksum) {
          throw Exception(
              'Data integrity check failed. Data may be corrupted.');
        }
      }

      return ArchivedFinancialData.fromJson(jsonData);
    } catch (e) {
      throw Exception('Failed to decrypt financial year data: $e');
    }
  }

  /// Get all financial years (active, closed, and archived)
  static Future<List<FinancialYearData>> getAllFinancialYears() async {
    final db = DriftService.instance;
    return await (db.select(db.financialYears)
          ..orderBy([(tbl) => OrderingTerm.desc(tbl.startDate)]))
        .get();
  }

  /// Get financial year summaries for display
  static Future<List<FinancialYearSummary>> getFinancialYearSummaries() async {
    final years = await getAllFinancialYears();
    final db = DriftService.instance;

    final summaries = <FinancialYearSummary>[];

    for (final year in years) {
      // Calculate transaction count
      int transactionCount = 0;

      if (year.status == FinancialYearStatus.active.name) {
        // Count from actual tables for active years
        final incomeCount = await (db.select(db.incomes)
              ..where((tbl) =>
                  tbl.dateEarned.isBiggerOrEqualValue(year.startDate) &
                  tbl.dateEarned.isSmallerOrEqualValue(year.endDate)))
            .get()
            .then((list) => list.length);

        final expenseCount = await (db.select(db.expenses)
              ..where((tbl) =>
                  tbl.dateSpent.isBiggerOrEqualValue(year.startDate) &
                  tbl.dateSpent.isSmallerOrEqualValue(year.endDate)))
            .get()
            .then((list) => list.length);

        transactionCount = incomeCount + expenseCount;
      } else {
        // For closed years, count would be stored or from encrypted data
        // For now, estimate from archived data
        if (year.encryptedData != null) {
          try {
            final archivedData = await getArchivedYearData(year.id);
            if (archivedData != null) {
              transactionCount =
                  archivedData.incomes.length + archivedData.expenses.length;
            }
          } catch (_) {
            transactionCount = 0;
          }
        }
      }

      summaries.add(FinancialYearSummary(
        id: year.id,
        name: year.name,
        startDate: year.startDate,
        endDate: year.endDate,
        status: FinancialYearStatus.values.firstWhere(
          (e) => e.name == year.status,
          orElse: () => FinancialYearStatus.active,
        ),
        totalIncome: year.totalIncome,
        totalExpense: year.totalExpense,
        netProfit: year.netProfit,
        transactionCount: transactionCount,
        closedAt: year.closedAt,
      ));
    }

    return summaries;
  }

  /// Update financial year metadata
  static Future<void> updateFinancialYear({
    required int yearId,
    String? name,
    String? description,
    String? notes,
  }) async {
    final db = DriftService.instance;

    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) {
      throw Exception('Financial year not found');
    }

    final year = years.first;

    await db.update(db.financialYears).replace(
          FinancialYearData(
            id: year.id,
            name: name ?? year.name,
            description: description ?? year.description,
            startDate: year.startDate,
            endDate: year.endDate,
            status: year.status,
            totalIncome: year.totalIncome,
            totalExpense: year.totalExpense,
            netProfit: year.netProfit,
            closedAt: year.closedAt,
            closedBy: year.closedBy,
            notes: notes ?? year.notes,
            encryptedData: year.encryptedData,
            dataChecksum: year.dataChecksum,
            createdAt: year.createdAt,
            updatedAt: DateTime.now(),
          ),
        );
  }

  /// Delete a financial year (only for archived years)
  static Future<void> deleteFinancialYear(int yearId) async {
    final db = DriftService.instance;

    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) {
      throw Exception('Financial year not found');
    }

    final year = years.first;

    // Only allow deletion of closed/archived years
    if (year.status == FinancialYearStatus.active.name) {
      throw Exception('Cannot delete active financial year. Close it first.');
    }

    // Delete the encryption key
    await _secureStorage.delete(key: '$_encryptionKeyPrefix$yearId');

    // Delete the record
    await (db.delete(db.financialYears)..where((tbl) => tbl.id.equals(yearId)))
        .go();
  }

  /// Export financial year data to JSON (for backup/export)
  static Future<String> exportFinancialYear(int yearId) async {
    final archivedData = await getArchivedYearData(yearId);
    if (archivedData == null) {
      throw Exception('No archived data found for this financial year');
    }
    final jsonData = jsonEncode(archivedData.toJson());

    // Get year info
    final db = DriftService.instance;
    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) {
      throw Exception('Financial year not found');
    }

    final year = years.first;

    // Create export package with metadata
    final exportData = {
      'metadata': {
        'yearName': year.name,
        'description': year.description,
        'startDate': year.startDate.toIso8601String(),
        'endDate': year.endDate.toIso8601String(),
        'closedAt': year.closedAt?.toIso8601String(),
        'totalIncome': year.totalIncome,
        'totalExpense': year.totalExpense,
        'netProfit': year.netProfit,
        'exportedAt': DateTime.now().toIso8601String(),
        'version': '1.0',
      },
      'data': jsonDecode(jsonData),
    };

    return jsonEncode(exportData);
  }

  /// Get monthly breakdown for a financial year
  static Future<List<Map<String, dynamic>>> getMonthlyBreakdown(
      int yearId) async {
    final db = DriftService.instance;

    final years = await (db.select(db.financialYears)
          ..where((tbl) => tbl.id.equals(yearId)))
        .get();

    if (years.isEmpty) {
      throw Exception('Financial year not found');
    }

    final year = years.first;

    if (year.status == FinancialYearStatus.active.name) {
      // Get from actual data
      final breakdown = <Map<String, dynamic>>[];

      DateTime currentMonth =
          DateTime(year.startDate.year, year.startDate.month, 1);

      while (currentMonth
          .isBefore(DateTime(year.endDate.year, year.endDate.month + 1, 1))) {
        final nextMonth =
            DateTime(currentMonth.year, currentMonth.month + 1, 1);
        final monthEnd = nextMonth.isAfter(year.endDate)
            ? year.endDate
            : nextMonth.subtract(const Duration(days: 1));

        final monthIncomes = await (db.select(db.incomes)
              ..where((tbl) =>
                  tbl.dateEarned.isBiggerOrEqualValue(currentMonth) &
                  tbl.dateEarned.isSmallerOrEqualValue(monthEnd)))
            .get();

        final monthExpenses = await (db.select(db.expenses)
              ..where((tbl) =>
                  tbl.dateSpent.isBiggerOrEqualValue(currentMonth) &
                  tbl.dateSpent.isSmallerOrEqualValue(monthEnd)))
            .get();

        final totalIncome = monthIncomes.fold<double>(
            0, (sum, e) => sum + (e.baseAmount ?? e.amount));
        final totalExpense = monthExpenses.fold<double>(
            0, (sum, e) => sum + (e.baseAmount ?? e.amount));

        breakdown.add({
          'month': currentMonth.month,
          'year': currentMonth.year,
          'monthName': _getMonthName(currentMonth.month),
          'income': totalIncome,
          'expense': totalExpense,
          'netProfit': totalIncome - totalExpense,
          'transactionCount': monthIncomes.length + monthExpenses.length,
        });

        currentMonth = nextMonth;
      }

      return breakdown;
    } else {
      // Get from archived data
      final archivedData = await getArchivedYearData(yearId);
      if (archivedData == null) {
        return [];
      }
      final breakdown = <Map<String, dynamic>>[];

      for (final income in archivedData.incomes) {
        final date = DateTime.parse(income['dateEarned'] as String);
        _addToBreakdown(
            breakdown,
            date,
            (income['baseAmount'] as num?)?.toDouble() ??
                (income['amount'] as num).toDouble(),
            0);
      }

      for (final expense in archivedData.expenses) {
        final date = DateTime.parse(expense['dateSpent'] as String);
        _addToBreakdown(
            breakdown,
            date,
            0,
            (expense['baseAmount'] as num?)?.toDouble() ??
                (expense['amount'] as num).toDouble());
      }

      return breakdown;
    }
  }

  static void _addToBreakdown(
    List<Map<String, dynamic>> breakdown,
    DateTime date,
    double income,
    double expense,
  ) {
    final key = '${date.year}-${date.month.toString().padLeft(2, '0')}';

    final existing = breakdown.cast<Map<String, dynamic>>().firstWhere(
      (item) => item['key'] == key,
      orElse: () {
        final newItem = {
          'key': key,
          'month': date.month,
          'year': date.year,
          'monthName': _getMonthName(date.month),
          'income': 0.0,
          'expense': 0.0,
          'netProfit': 0.0,
          'transactionCount': 0,
        };
        breakdown.add(newItem);
        return newItem;
      },
    );

    existing['income'] = (existing['income'] as double) + income;
    existing['expense'] = (existing['expense'] as double) + expense;
    existing['netProfit'] =
        (existing['income'] as double) - (existing['expense'] as double);
    existing['transactionCount'] = (existing['transactionCount'] as int) + 1;
  }

  static String _getMonthName(int month) {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December'
    ];
    return months[month - 1];
  }

  /// Initialize with default financial year if none exists
  static Future<void> initializeDefaultYear() async {
    final existing = await getActiveFinancialYear();
    if (existing != null) return;

    final now = DateTime.now();
    final yearStart = DateTime(now.year, 1, 1);
    final yearEnd = DateTime(now.year, 12, 31);

    await createFinancialYear(
      name: 'FY ${now.year}',
      description: 'Default financial year for ${now.year}',
      startDate: yearStart,
      endDate: yearEnd,
    );
  }
}
