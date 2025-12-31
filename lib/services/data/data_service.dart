import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:crypto/crypto.dart';
import 'package:open_file/open_file.dart';
import 'dart:typed_data';
import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../security/secure_storage_service.dart';
import '../../core/utils/currency_formatter.dart';

typedef EncryptKey = enc.Key;

enum ExportFormat { csv, excel, pdf }
enum ExportType {
  all,
  incomes,
  expenses,
  investments,
  savings,
  creditors,
  debtors
}

class DataService {
  static const _secureStorage = FlutterSecureStorage();
  static const _encryptionKey = 'data_encryption_key';

  // Initialize or get encryption key
  static Future<EncryptKey> _getEncryptionKey() async {
    // No-op dummy key for no-encryption in this environment
    final keyBytes = Uint8List(32);
    return enc.Key(keyBytes);
  }

  // Encrypt data (simple base64 encoding for now - full encryption requires IV handling)
  static String _encryptData(String data, EncryptKey key) {
    // No-op encryption for compatibility in this environment
    return data;
  }

  // Decrypt data
  static String _decryptData(String encrypted, EncryptKey key) {
    // No-op decryption for compatibility in this environment
    return encrypted;
  }

  // Export data to file
  static Future<String> exportData({
    required ExportFormat format,
    required ExportType type,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    // Request storage permission
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      throw Exception('Storage permission not granted');
    }

    final db = DriftService.instance;
    final key = await _getEncryptionKey();

    // Get data based on type
    final data = await _getData(db, type, startDate, endDate);

    // Generate filename
    final filename = _generateFilename(type, format);

    // Export based on format
    String filePath;
    switch (format) {
      case ExportFormat.csv:
        filePath = await _exportToCsv(data, filename, key);
        break;
      case ExportFormat.excel:
        filePath = await _exportToExcel(data, filename, key);
        break;
      case ExportFormat.pdf:
        filePath = await _exportToPdf(data, filename, key);
        break;
    }

    return filePath;
  }

  // Get data from database
  static Future<List<Map<String, dynamic>>> _getData(
    AppDatabase db,
    ExportType type,
    DateTime? startDate,
    DateTime? endDate,
  ) async {
    List<Map<String, dynamic>> result = [];

    switch (type) {
      case ExportType.incomes:
        final incomes = await db.select(db.incomes).get();
        result = incomes
            .map((income) => {
                  'id': income.id,
                  'date': income.dateEarned.toIso8601String(),
                  'amount': income.amount,
                  'description': income.description,
                  'type': income.type,
                  'status': income.status,
                  'medium': income.medium,
                  'account_reference': income.accountReference,
                  'transaction_reference': income.transactionReference,
                  'is_recurring': income.isRecurring ? 'Yes' : 'No',
                  'created_at': income.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.expenses:
        final expenses = await db.select(db.expenses).get();
        result = expenses
            .map((expense) => {
                  'id': expense.id,
                  'date': expense.dateSpent.toIso8601String(),
                  'amount': expense.amount,
                  'description': expense.description,
                  'category': expense.category,
                  'subcategory': expense.subcategory,
                  'method': expense.method,
                  'vendor': expense.vendor,
                  'location': expense.location,
                  'is_planned': expense.isPlanned ? 'Yes' : 'No',
                  'is_recurring': expense.isRecurring ? 'Yes' : 'No',
                  'created_at': expense.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.investments:
        final investments = await db.select(db.investments).get();
        result = investments
            .map((inv) => {
                  'id': inv.id,
                  'name': inv.name,
                  'type': inv.type,
                  'start_date': inv.startDate.toIso8601String(),
                  'maturity_date': inv.maturityDate?.toIso8601String(),
                  'initial_investment': inv.initialInvestment,
                  'current_value': inv.currentValue,
                  'expected_return': inv.expectedReturn,
                  'risk_level': inv.riskLevel,
                  'status': inv.status,
                  'institution': inv.institution,
                  'created_at': inv.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.savings:
        final savings = await db.select(db.savingsAccounts).get();
        result = savings
            .map((sav) => {
                  'id': sav.id,
                  'account_name': sav.accountName,
                  'type': sav.type,
                  'current_balance': sav.currentBalance,
                  'target_amount': sav.targetAmount,
                  'interest_rate': sav.interestRate,
                  'opening_date': sav.openingDate.toIso8601String(),
                  'status': sav.status,
                  'institution': sav.institution,
                  'created_at': sav.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.creditors:
        final creditors = await db.select(db.creditors).get();
        result = creditors
            .map((cred) => {
                  'id': cred.id,
                  'name': cred.name,
                  'amount_owed': cred.amountOwed,
                  'amount_paid': cred.amountPaid,
                  'remaining': cred.amountOwed - cred.amountPaid,
                  'due_date': cred.dueDate?.toIso8601String(),
                  'interest_rate': cred.interestRate,
                  'interest_type': cred.interestType,
                  'contact': cred.contactInfo,
                  'status': cred.status,
                  'created_at': cred.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.debtors:
        final debtors = await db.select(db.debtors).get();
        result = debtors
            .map((deb) => {
                  'id': deb.id,
                  'name': deb.name,
                  'amount_owed': deb.amountOwed,
                  'amount_repaid': deb.amountRepaid,
                  'remaining': deb.amountOwed - deb.amountRepaid,
                  'repayment_date': deb.repaymentDate?.toIso8601String(),
                  'contact': deb.contactInfo,
                  'collateral': deb.collateral,
                  'status': deb.status,
                  'created_at': deb.createdAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.all:
        // Export all data
        final allIncomes =
            await _getData(db, ExportType.incomes, startDate, endDate);
        final allExpenses =
            await _getData(db, ExportType.expenses, startDate, endDate);
        final allInvestments =
            await _getData(db, ExportType.investments, startDate, endDate);
        final allSavings =
            await _getData(db, ExportType.savings, startDate, endDate);
        final allCreditors =
            await _getData(db, ExportType.creditors, startDate, endDate);
        final allDebtors =
            await _getData(db, ExportType.debtors, startDate, endDate);

        result.addAll([
          ...allIncomes,
          ...allExpenses,
          ...allInvestments,
          ...allSavings,
          ...allCreditors,
          ...allDebtors
        ]);
        break;
    }

    return result;
  }

  // Export to CSV
  static Future<String> _exportToCsv(
    List<Map<String, dynamic>> data,
    String filename,
    EncryptKey key,
  ) async {
    if (data.isEmpty) {
      final dir = await getExternalStorageDirectory();
      if (dir == null) throw Exception('External storage not available');
      final file = File('${dir.path}/$filename.csv');
      await file.writeAsString('No data available');
      return file.path;
    }

    // Convert map list to list of lists for CSV
    final List<List<dynamic>> csvList = [];
    if (data.isNotEmpty) {
      csvList.add(data.first.keys.toList());
      for (final row in data) {
        csvList.add(row.values.toList());
      }
    }

    final csvData = const ListToCsvConverter().convert(csvList);
    final encryptedData = _encryptData(csvData, key);

    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('External storage not available');
    final file = File('${dir.path}/$filename.csv');
    await file.writeAsString(encryptedData);

    return file.path;
  }

  // Export to Excel
  static Future<String> _exportToExcel(
    List<Map<String, dynamic>> data,
    String filename,
    EncryptKey key,
  ) async {
    final excel = Excel.createExcel();

    if (data.isEmpty) {
      final dir = await getExternalStorageDirectory();
      if (dir == null) throw Exception('External storage not available');
      final file = File('${dir.path}/$filename.xlsx');
      await file.create();
      return file.path;
    }

    final sheetName = excel.getDefaultSheet();
    if (sheetName == null) return '';
    final sheet = excel[sheetName];

    // Add headers
    if (data.isNotEmpty) {
      final headers = data.first.keys.toList();
      for (var i = 0; i < headers.length; i++) {
        sheet
            .cell(CellIndex.indexByColumnRow(rowIndex: 0, columnIndex: i))
            .value = TextCellValue(_formatHeader(headers[i]));
      }

      // Add data rows
      for (var row = 0; row < data.length; row++) {
        final rowData = data[row];
        final values = rowData.values.toList();
        for (var col = 0; col < values.length; col++) {
          final value = values[col];
          sheet
              .cell(CellIndex.indexByColumnRow(
                  rowIndex: row + 1, columnIndex: col))
              .value = TextCellValue(value?.toString() ?? '');
        }
      }
    }

    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('External storage not available');
    final file = File('${dir.path}/$filename.xlsx');

    // Save as binary Excel file (not encrypted for compatibility)
    final bytes = excel.encode();
    if (bytes == null) throw Exception('Failed to encode Excel file');
    await file.writeAsBytes(bytes);

    return file.path;
  }

  // Export to PDF
  static Future<String> _exportToPdf(
    List<Map<String, dynamic>> data,
    String filename,
    EncryptKey key,
  ) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Text('Ventures - Financial Data Export',
                    style: pw.TextStyle(
                      fontSize: 24,
                      fontWeight: pw.FontWeight.bold,
                    )),
              ),
              pw.SizedBox(height: 20),
              if (data.isNotEmpty) ...[
                pw.Table.fromTextArray(
                  context: context,
                  data: [
                    data.first.keys.map(_formatHeader).toList(),
                    ...data.map((row) =>
                        row.values.map((v) => v?.toString() ?? '').toList()),
                  ],
                  border:
                      pw.TableBorder.all(color: PdfColor.fromHex('#e0e0e0')),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ] else ...[
                pw.Text('No data available'),
              ],
            ],
          );
        },
      ),
    );

    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('External storage not available');
    final file = File('${dir.path}/$filename.pdf');

    final bytes = await pdf.save();
    final encryptedData = _encryptData(base64Encode(bytes), key);
    await file.writeAsString(encryptedData);

    return file.path;
  }

  // Import data from file
  static Future<bool> importData(String filePath) async {
    try {
      final key = await _getEncryptionKey();
      final file = File(filePath);
      final encryptedData = await file.readAsString();
      final decryptedData = _decryptData(encryptedData, key);

      // Determine file type and parse
      if (filePath.endsWith('.csv')) {
        final rows = const CsvToListConverter().convert(decryptedData);
        // TODO: Import rows into database
        return true;
      } else if (filePath.endsWith('.xlsx')) {
        final decoded = base64Decode(decryptedData);
        final excel = Excel.decodeBytes(decoded);
        // TODO: Import Excel data
        return true;
      }
      return false;
    } catch (e) {
      print('Import error: $e');
      return false;
    }
  }

  // Backup all data including settings, PIN, and financial years
  static Future<String> backupData() async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      throw Exception('Storage permission not granted');
    }

    final db = DriftService.instance;

    // Get all application data
    final allData = {
      'version': '1.0',
      'backup_date': DateTime.now().toIso8601String(),
      'app_version': '1.0.0',

      // Financial data
      'incomes': await db.select(db.incomes).get(),
      'expenses': await db.select(db.expenses).get(),
      'investments': await db.select(db.investments).get(),
      'savings': await db.select(db.savingsAccounts).get(),
      'creditors': await db.select(db.creditors).get(),
      'debtors': await db.select(db.debtors).get(),
      'notes': await db.select(db.planningNotes).get(),
      'budgets': await db.select(db.budgets).get(),
      'insights': await db.select(db.aIInsights).get(),
      'transactions': await db.select(db.transactions).get(),

      // Financial years
      'financial_years': await db.select(db.financialYears).get(),

      // Settings (from secure storage) - using static methods
      'settings': {
        'selected_currency': await SecureStorageService.getSelectedCurrency(),
        'selected_theme': await SecureStorageService.getSelectedTheme(),
        // Note: PIN hash and setup status are NOT included for security reasons
        // User will need to set up PIN again after restore
      },
    };

    final jsonString = jsonEncode(allData);

    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('External storage not available');
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final file = File('${dir.path}/ventures_backup_$timestamp.json');
    await file.writeAsString(jsonString);

    return file.path;
  }

  // Restore data from backup file
  static Future<Map<String, dynamic>> restoreData(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw Exception('Backup file not found');
      }

      final jsonString = await file.readAsString();
      final allData = jsonDecode(jsonString) as Map<String, dynamic>;

      // Verify backup version
      final version = allData['version'] as String?;
      if (version == null) {
        throw Exception('Invalid backup file format');
      }

      final db = DriftService.instance;
      final results = <String, dynamic>{};

      // Use transaction for atomic restore
      await db.transaction(() async {
        // Clear existing data
        await _clearAllTables(db);

        // Restore incomes
        final incomes = allData['incomes'] as List?;
        if (incomes != null && incomes.isNotEmpty) {
          int count = 0;
          for (final item in incomes) {
            try {
              final data = _parseIncomeData(item);
              await db.into(db.incomes).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring income: $e');
            }
          }
          results['incomes_restored'] = count;
        }

        // Restore expenses
        final expenses = allData['expenses'] as List?;
        if (expenses != null && expenses.isNotEmpty) {
          int count = 0;
          for (final item in expenses) {
            try {
              final data = _parseExpenseData(item);
              await db.into(db.expenses).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring expense: $e');
            }
          }
          results['expenses_restored'] = count;
        }

        // Restore investments
        final investments = allData['investments'] as List?;
        if (investments != null && investments.isNotEmpty) {
          int count = 0;
          for (final item in investments) {
            try {
              final data = _parseInvestmentData(item);
              await db.into(db.investments).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring investment: $e');
            }
          }
          results['investments_restored'] = count;
        }

        // Restore savings
        final savings = allData['savings'] as List?;
        if (savings != null && savings.isNotEmpty) {
          int count = 0;
          for (final item in savings) {
            try {
              final data = _parseSavingsData(item);
              await db.into(db.savingsAccounts).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring savings: $e');
            }
          }
          results['savings_restored'] = count;
        }

        // Restore creditors
        final creditors = allData['creditors'] as List?;
        if (creditors != null && creditors.isNotEmpty) {
          int count = 0;
          for (final item in creditors) {
            try {
              final data = _parseCreditorData(item);
              await db.into(db.creditors).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring creditor: $e');
            }
          }
          results['creditors_restored'] = count;
        }

        // Restore debtors
        final debtors = allData['debtors'] as List?;
        if (debtors != null && debtors.isNotEmpty) {
          int count = 0;
          for (final item in debtors) {
            try {
              final data = _parseDebtorData(item);
              await db.into(db.debtors).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring debtor: $e');
            }
          }
          results['debtors_restored'] = count;
        }

        // Restore budgets
        final budgets = allData['budgets'] as List?;
        if (budgets != null && budgets.isNotEmpty) {
          int count = 0;
          for (final item in budgets) {
            try {
              final data = _parseBudgetData(item);
              await db.into(db.budgets).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring budget: $e');
            }
          }
          results['budgets_restored'] = count;
        }

        // Restore notes
        final notes = allData['notes'] as List?;
        if (notes != null && notes.isNotEmpty) {
          int count = 0;
          for (final item in notes) {
            try {
              final data = _parseNotesData(item);
              await db.into(db.planningNotes).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring note: $e');
            }
          }
          results['notes_restored'] = count;
        }

        // Restore insights
        final insights = allData['insights'] as List?;
        if (insights != null && insights.isNotEmpty) {
          int count = 0;
          for (final item in insights) {
            try {
              final data = _parseInsightsData(item);
              await db.into(db.aIInsights).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring insight: $e');
            }
          }
          results['insights_restored'] = count;
        }

        // Restore financial years
        final financialYears = allData['financial_years'] as List?;
        if (financialYears != null && financialYears.isNotEmpty) {
          int count = 0;
          for (final item in financialYears) {
            try {
              final data = _parseFinancialYearData(item);
              await db.into(db.financialYears).insert(data);
              count++;
            } catch (e) {
              debugPrint('Error restoring financial year: $e');
            }
          }
          results['financial_years_restored'] = count;
        }
      });

      // Restore settings
      final settings = allData['settings'] as Map<String, dynamic>?;
      if (settings != null) {
        try {
          final currency = settings['selected_currency'] as String?;
          if (currency != null) {
            await SecureStorageService.setSelectedCurrency(currency);
          }

          final theme = settings['selected_theme'] as String?;
          if (theme != null) {
            await SecureStorageService.setSelectedTheme(theme);
          }

          results['settings_restored'] = true;
        } catch (e) {
          debugPrint('Error restoring settings: $e');
          results['settings_restored'] = false;
        }
      }

      results['success'] = true;
      results['backup_date'] = allData['backup_date'];
      return results;
    } catch (e) {
      debugPrint('Restore error: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Helper: Clear all tables
  static Future<void> _clearAllTables(AppDatabase db) async {
    await db.delete(db.incomes).go();
    await db.delete(db.expenses).go();
    await db.delete(db.investments).go();
    await db.delete(db.savingsAccounts).go();
    await db.delete(db.creditors).go();
    await db.delete(db.debtors).go();
    await db.delete(db.planningNotes).go();
    await db.delete(db.budgets).go();
    await db.delete(db.aIInsights).go();
    await db.delete(db.transactions).go();
    await db.delete(db.financialYears).go();
  }

  // Helper parsers for restore
  static IncomesCompanion _parseIncomeData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return IncomesCompanion.insert(
      dateEarned: DateTime.parse(map['date_earned'] as String),
      amount: map['amount'] as double,
      description: map['description'] as String,
      type: map['type'] as String,
      status: map['status'] as String? ?? 'pending',
      medium: map['medium'] as String? ?? 'other',
      tags: map['tags'] as List<String>? ?? [],
      isRecurring: map['is_recurring'] as bool? ?? false,
      receiptPaths: map['receipt_paths'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static ExpensesCompanion _parseExpenseData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return ExpensesCompanion.insert(
      dateSpent: DateTime.parse(map['date_spent'] as String),
      amount: map['amount'] as double,
      description: map['description'] as String,
      category: map['category'] as String,
      method: map['method'] as String? ?? 'cash',
      isPlanned: map['is_planned'] as bool? ?? false,
      tags: map['tags'] as List<String>? ?? [],
      isRecurring: map['is_recurring'] as bool? ?? false,
      receiptPaths: map['receipt_paths'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static InvestmentsCompanion _parseInvestmentData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return InvestmentsCompanion.insert(
      name: map['name'] as String,
      type: map['type'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      initialInvestment: map['initial_investment'] as double,
      currentValue: map['current_value'] as double,
      riskLevel: map['risk_level'] as String? ?? 'medium',
      status: map['status'] as String? ?? 'active',
      documents: map['documents'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static SavingsAccountsCompanion _parseSavingsData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return SavingsAccountsCompanion.insert(
      accountName: map['account_name'] as String,
      type: map['type'] as String,
      currentBalance: map['current_balance'] as double,
      targetAmount: map['target_amount'] as double? ?? 0,
      openingDate: DateTime.parse(map['opening_date'] as String),
      isActive: map['is_active'] as bool? ?? true,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static CreditorsCompanion _parseCreditorData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return CreditorsCompanion.insert(
      name: map['name'] as String,
      amountOwed: map['amount_owed'] as double,
      amountPaid: map['amount_paid'] as double? ?? 0,
      borrowDate: DateTime.parse(map['borrow_date'] as String),
      status: map['status'] as String? ?? 'active',
      documents: map['documents'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static DebtorsCompanion _parseDebtorData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return DebtorsCompanion.insert(
      name: map['name'] as String,
      amountOwed: map['amount_owed'] as double,
      amountRepaid: map['amount_repaid'] as double? ?? 0,
      lentDate: DateTime.parse(map['lent_date'] as String),
      status: map['status'] as String? ?? 'active',
      documents: map['documents'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static BudgetsCompanion _parseBudgetData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return BudgetsCompanion.insert(
      name: map['name'] as String,
      category: map['category'] as String,
      amount: map['amount'] as double,
      spent: map['spent'] as double? ?? 0,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      period: map['period'] as String? ?? 'monthly',
      isActive: map['is_active'] as bool? ?? true,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static PlanningNotesCompanion _parseNotesData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return PlanningNotesCompanion.insert(
      title: map['title'] as String,
      content: map['content'] as String,
      category: map['category'] as String? ?? 'general',
      tags: map['tags'] as List<String>? ?? [],
      isCompleted: map['is_completed'] as bool? ?? false,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  static AIInsightsCompanion _parseInsightsData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return AIInsightsCompanion.insert(
      generatedAt: map['generated_at'] != null
          ? DateTime.parse(map['generated_at'] as String)
          : now,
      type: map['type'] as String? ?? 'general',
      title: map['title'] as String? ?? 'Insight',
      description: map['description'] as String? ?? map['content'] as String? ?? '',
      isRead: map['is_read'] as bool? ?? false,
      isActioned: map['is_actioned'] as bool? ?? false,
      actions: map['actions'] as List<String>? ?? [],
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
    );
  }

  static FinancialYearsCompanion _parseFinancialYearData(dynamic item) {
    final map = item as Map<String, dynamic>;
    final now = DateTime.now();
    return FinancialYearsCompanion.insert(
      name: map['name'] as String,
      startDate: DateTime.parse(map['start_date'] as String),
      endDate: DateTime.parse(map['end_date'] as String),
      status: map['status'] as String,
      createdAt: map['created_at'] != null
          ? DateTime.parse(map['created_at'] as String)
          : now,
      updatedAt: now,
    );
  }

  // Open exported file
  static Future<void> openFile(String filePath) async {
    final result = await OpenFile.open(filePath);
    print('File opened: $result');
  }

  // Generate filename
  static String _generateFilename(ExportType type, ExportFormat format) {
    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final typeStr = type.toString().split('.').last;
    final formatStr = format.toString().split('.').last;
    return 'ventures_${typeStr}_$timestamp.$formatStr';
  }

  // Format header for display
  static String _formatHeader(String header) {
    return header
        .split('_')
        .map((word) =>
            word.isEmpty ? '' : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }
}
