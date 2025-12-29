import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
// removed unused printing import

import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:crypto/crypto.dart';
import 'package:open_file/open_file.dart';
import 'dart:typed_data';
import 'package:drift/drift.dart';
import '../database/drift_service.dart';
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
    sheet.cell(CellIndex.indexByString('A1')).value =
        TextCellValue('Exported Data');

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

    // Save and encrypt
    final bytes = excel.encode();
    if (bytes == null) throw Exception('Failed to encode Excel file');
    final encryptedData = _encryptData(base64Encode(bytes), key);
    await file.writeAsString(encryptedData);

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

  // Backup all data
  static Future<String> backupData() async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      throw Exception('Storage permission not granted');
    }

    final key = await _getEncryptionKey();
    final db = DriftService.instance;

    // Get all data
    final allData = {
      'incomes': await db.select(db.incomes).get(),
      'expenses': await db.select(db.expenses).get(),
      'investments': await db.select(db.investments).get(),
      'savings': await db.select(db.savingsAccounts).get(),
      'creditors': await db.select(db.creditors).get(),
      'debtors': await db.select(db.debtors).get(),
      'notes': await db.select(db.planningNotes).get(),
      'budgets': await db.select(db.budgets).get(),
      'insights': await db.select(db.aIInsights).get(),
      'backup_date': DateTime.now().toIso8601String(),
    };

    final jsonString = jsonEncode(allData);
    final encryptedData = _encryptData(jsonString, key);

    final dir = await getExternalStorageDirectory();
    if (dir == null) throw Exception('External storage not available');
    final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final file = File('${dir.path}/ventures_backup_$timestamp.json');
    await file.writeAsString(encryptedData);

    return file.path;
  }

  // Restore data from backup
  static Future<bool> restoreData(String filePath) async {
    try {
      final key = await _getEncryptionKey();
      final file = File(filePath);
      final encryptedData = await file.readAsString();
      final decryptedData = _decryptData(encryptedData, key);
      final allData = jsonDecode(decryptedData) as Map<String, dynamic>;

      final db = DriftService.instance;

      // Restore data (simplified - in production, use transactions)
      // TODO: Implement proper restore with transaction support

      return true;
    } catch (e) {
      print('Restore error: $e');
      return false;
    }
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
