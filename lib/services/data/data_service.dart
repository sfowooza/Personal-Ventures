import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:drift/drift.dart' as drift;
import 'package:url_launcher/url_launcher.dart';

import 'package:path_provider/path_provider.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:encrypt/encrypt.dart' as enc;
import 'package:open_file/open_file.dart';
import '../database/drift_service.dart';
import '../security/secure_storage_service.dart';
import '../security/encryption_service.dart';
import '../../core/constants/app_constants.dart';

typedef EncryptKey = enc.Key;

enum ExportFormat { csv, excel, pdf }

enum ExportType {
  all,
  incomes,
  expenses,
  investments,
  savings,
  creditors,
  debtors,
  businesses,
  transactions
}

class DataService {
  static const _secureStorage = FlutterSecureStorage();
  static const _encryptionKey = 'data_encryption_key';

  // Initialize or get encryption key
  static Future<EncryptKey> _getEncryptionKey() async {
    // Try to get existing key from secure storage
    final storedKey = await _secureStorage.read(key: _encryptionKey);
    if (storedKey != null) {
      return enc.Key(base64Decode(storedKey));
    }
    // Generate a new random key and store it
    final newKey = EncryptionService.generateRandomKey();
    await _secureStorage.write(
      key: _encryptionKey,
      value: base64Encode(newKey.bytes),
    );
    return newKey;
  }

  // Decrypt legacy encrypted CSV exports (new exports are plain files).
  static String _decryptData(String encrypted, EncryptKey key) {
    return EncryptionService.decryptData(encrypted, key);
  }

  // Export data to file
  static Future<String> exportData({
    required ExportFormat format,
    required ExportType type,
    DateTime? startDate,
    DateTime? endDate,
    String? customPath,
  }) async {
    final db = DriftService.instance;

    // Export only the user's real data — no fabricated sample rows.
    final data = await _getData(db, type, startDate, endDate);

    // Generate filename
    final filename = _generateFilename(type, format);

    // Use app's documents directory (no permission needed)
    final dir = await getApplicationDocumentsDirectory();
    final saveDir = Directory(dir.path);
    if (!await saveDir.exists()) {
      await saveDir.create(recursive: true);
    }

    // Export based on format. CSV/PDF/Excel are plain, readable files.
    String filePath;
    switch (format) {
      case ExportFormat.csv:
        filePath = await _exportToCsv(data, filename, saveDir);
        break;
      case ExportFormat.excel:
        filePath = await _exportToExcel(data, filename, saveDir);
        break;
      case ExportFormat.pdf:
        filePath = await _exportToPdf(data, filename, saveDir);
        break;
    }

    return filePath;
  }

  /// Honour the optional export date range. Each row carries at least one ISO
  /// date field; pick the most specific one present and compare it.
  static bool _withinExportRange(
    Map<String, dynamic> row,
    DateTime? startDate,
    DateTime? endDate,
  ) {
    if (startDate == null && endDate == null) return true;

    final dateValue = row['date'] ??
        row['date_earned'] ??
        row['date_spent'] ??
        row['start_date'] ??
        row['opening_date'] ??
        row['repayment_date'] ??
        row['due_date'] ??
        row['created_at'];
    if (dateValue == null) return true;

    final date = DateTime.tryParse(dateValue.toString());
    if (date == null) return true;
    if (startDate != null && date.isBefore(startDate)) return false;
    if (endDate != null && date.isAfter(endDate)) return false;
    return true;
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
                  'currency_code': income.currencyCode ?? 'UGX',
                  'base_amount': income.baseAmount ?? income.amount,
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
                  'currency_code': expense.currencyCode ?? 'UGX',
                  'base_amount': expense.baseAmount ?? expense.amount,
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

      case ExportType.businesses:
        final businesses = await db.select(db.businesses).get();
        result = businesses
            .map((biz) => {
                  'id': biz.id,
                  'name': biz.name,
                  'type': biz.type,
                  'description': biz.description,
                  'revenue': biz.revenue,
                  'expenses': biz.expenses,
                  'profit': biz.profit,
                  'location': biz.location,
                  'contact_info': biz.contactInfo,
                  'registration_number': biz.registrationNumber,
                  'tax_id': biz.taxId,
                  'status': biz.status,
                  'notes': biz.notes,
                  'created_at': biz.createdAt.toIso8601String(),
                  'updated_at': biz.updatedAt.toIso8601String(),
                })
            .toList();
        break;

      case ExportType.transactions:
        final transactions = await db.select(db.transactions).get();
        result = transactions
            .map((txn) => {
                  'id': txn.id,
                  'date': txn.date.toIso8601String(),
                  'amount': txn.amount,
                  'description': txn.description,
                  'type': txn.type,
                  'category': txn.category,
                  'entity_type': txn.entityType,
                  'parent_entity_id': txn.parentEntityId,
                  'reference': txn.reference,
                  'notes': txn.notes,
                  'created_at': txn.createdAt.toIso8601String(),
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
        final allBusinesses =
            await _getData(db, ExportType.businesses, startDate, endDate);
        final allTransactions =
            await _getData(db, ExportType.transactions, startDate, endDate);

        result.addAll([
          ...allIncomes,
          ...allExpenses,
          ...allInvestments,
          ...allSavings,
          ...allCreditors,
          ...allDebtors,
          ...allBusinesses,
          ...allTransactions
        ]);
        break;
    }

    if (startDate != null || endDate != null) {
      result = result
          .where((row) => _withinExportRange(row, startDate, endDate))
          .toList();
    }

    return result;
  }

  // Export to CSV — plain readable CSV, no encryption.
  static Future<String> _exportToCsv(
    List<Map<String, dynamic>> data,
    String filename,
    Directory saveDir,
  ) async {
    if (data.isEmpty) {
      final file = File('${saveDir.path}/$filename.csv');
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

    final file = File('${saveDir.path}/$filename.csv');
    await file.writeAsString(csvData);

    return file.path;
  }

  // Export to Excel — multi-sheet workbook with one sheet per data type
  static Future<String> _exportToExcel(
    List<Map<String, dynamic>> data,
    String filename,
    Directory saveDir,
  ) async {
    final excel = Excel.createExcel();

    if (data.isEmpty) {
      final file = File('${saveDir.path}/$filename.xlsx');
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

    final file = File('${saveDir.path}/$filename.xlsx');

    // Save as binary Excel file (not encrypted for compatibility)
    final bytes = excel.encode();
    if (bytes == null) throw Exception('Failed to encode Excel file');
    await file.writeAsBytes(bytes);

    return file.path;
  }

  /// Export all financial data to a multi-sheet Excel workbook.
  /// Each data type gets its own worksheet: Incomes, Expenses, Investments,
  /// Savings, Creditors, Debtors, Businesses, Transactions, Summary.
  static Future<String> exportToExcelMultiSheet({
    String? customPath,
  }) async {
    final db = DriftService.instance;

    // Fetch all data types separately to avoid type casting issues
    final incomes = await db.select(db.incomes).get();
    final expenses = await db.select(db.expenses).get();
    final investments = await db.select(db.investments).get();
    final savings = await db.select(db.savingsAccounts).get();
    final creditors = await db.select(db.creditors).get();
    final debtors = await db.select(db.debtors).get();
    final businesses = await db.select(db.businesses).get();
    final transactions = await db.select(db.transactions).get();

    final excel = Excel.createExcel();
    final defaultSheet = excel.getDefaultSheet();
    if (defaultSheet != null) {
      try {
        excel.delete(defaultSheet);
      } catch (_) {
        // Ignore if the default sheet can't be deleted
      }
    }

    // ── Incomes sheet ──
    _writeSheet(
      excel,
      'Incomes',
      headers: [
        'ID',
        'Date',
        'Amount',
        'Description',
        'Type',
        'Status',
        'Medium',
        'Recurring',
        'Created At'
      ],
      rows: incomes
          .map((i) => [
                i.id.toString(),
                i.dateEarned.toIso8601String(),
                i.amount.toString(),
                i.description,
                i.type,
                i.status,
                i.medium,
                i.isRecurring ? 'Yes' : 'No',
                i.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Expenses sheet ──
    _writeSheet(
      excel,
      'Expenses',
      headers: [
        'ID',
        'Date',
        'Amount',
        'Description',
        'Category',
        'Subcategory',
        'Method',
        'Vendor',
        'Location',
        'Planned',
        'Recurring',
        'Created At'
      ],
      rows: expenses
          .map((e) => [
                e.id.toString(),
                e.dateSpent.toIso8601String(),
                e.amount.toString(),
                e.description,
                e.category ?? '',
                e.subcategory ?? '',
                e.method ?? '',
                e.vendor ?? '',
                e.location ?? '',
                e.isPlanned ? 'Yes' : 'No',
                e.isRecurring ? 'Yes' : 'No',
                e.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Investments sheet ──
    _writeSheet(
      excel,
      'Investments',
      headers: [
        'ID',
        'Name',
        'Type',
        'Start Date',
        'Maturity Date',
        'Initial Investment',
        'Current Value',
        'Expected Return %',
        'Risk Level',
        'Status',
        'Institution',
        'Created At'
      ],
      rows: investments
          .map((inv) => [
                inv.id.toString(),
                inv.name,
                inv.type,
                inv.startDate.toIso8601String(),
                inv.maturityDate?.toIso8601String() ?? '',
                inv.initialInvestment.toString(),
                inv.currentValue.toString(),
                inv.expectedReturn.toString(),
                inv.riskLevel,
                inv.status,
                inv.institution ?? '',
                inv.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Savings sheet ──
    _writeSheet(
      excel,
      'Savings',
      headers: [
        'ID',
        'Account Name',
        'Type',
        'Current Balance',
        'Target Amount',
        'Interest Rate %',
        'Opening Date',
        'Status',
        'Institution',
        'Created At'
      ],
      rows: savings
          .map((s) => [
                s.id.toString(),
                s.accountName,
                s.type,
                s.currentBalance.toString(),
                s.targetAmount.toString(),
                s.interestRate?.toString() ?? '',
                s.openingDate.toIso8601String(),
                s.status,
                s.institution ?? '',
                s.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Creditors sheet ──
    _writeSheet(
      excel,
      'Creditors',
      headers: [
        'ID',
        'Name',
        'Amount Owed',
        'Amount Paid',
        'Remaining',
        'Due Date',
        'Interest Rate %',
        'Interest Type',
        'Contact',
        'Status',
        'Created At'
      ],
      rows: creditors
          .map((c) => [
                c.id.toString(),
                c.name,
                c.amountOwed.toString(),
                c.amountPaid.toString(),
                (c.amountOwed - c.amountPaid).toString(),
                c.dueDate?.toIso8601String() ?? '',
                c.interestRate?.toString() ?? '',
                c.interestType ?? '',
                c.contactInfo ?? '',
                c.status,
                c.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Debtors sheet ──
    _writeSheet(
      excel,
      'Debtors',
      headers: [
        'ID',
        'Name',
        'Amount Owed',
        'Amount Repaid',
        'Remaining',
        'Repayment Date',
        'Contact',
        'Collateral',
        'Status',
        'Created At'
      ],
      rows: debtors
          .map((d) => [
                d.id.toString(),
                d.name,
                d.amountOwed.toString(),
                d.amountRepaid.toString(),
                (d.amountOwed - d.amountRepaid).toString(),
                d.repaymentDate?.toIso8601String() ?? '',
                d.contactInfo ?? '',
                d.collateral ?? '',
                d.status,
                d.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Businesses sheet ──
    _writeSheet(
      excel,
      'Businesses',
      headers: [
        'ID',
        'Name',
        'Type',
        'Description',
        'Revenue',
        'Expenses',
        'Profit',
        'Location',
        'Contact Info',
        'Registration Number',
        'Tax ID',
        'Status',
        'Notes',
        'Created At',
        'Updated At'
      ],
      rows: businesses
          .map((b) => [
                b.id.toString(),
                b.name,
                b.type,
                b.description ?? '',
                b.revenue.toString(),
                b.expenses.toString(),
                b.profit.toString(),
                b.location ?? '',
                b.contactInfo ?? '',
                b.registrationNumber ?? '',
                b.taxId ?? '',
                b.status,
                b.notes ?? '',
                b.createdAt.toIso8601String(),
                b.updatedAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Transactions sheet ──
    _writeSheet(
      excel,
      'Transactions',
      headers: [
        'ID',
        'Date',
        'Amount',
        'Description',
        'Type',
        'Category',
        'Entity Type',
        'Reference',
        'Notes',
        'Created At'
      ],
      rows: transactions
          .map((t) => [
                t.id.toString(),
                t.date.toIso8601String(),
                t.amount.toString(),
                t.description,
                t.type,
                t.category ?? '',
                t.entityType ?? '',
                t.reference ?? '',
                t.notes ?? '',
                t.createdAt.toIso8601String(),
              ])
          .toList(),
    );

    // ── Summary sheet ──
    final totalIncome =
        incomes.fold<double>(0, (s, i) => s + (i.baseAmount ?? i.amount));
    final totalExpenses =
        expenses.fold<double>(0, (s, e) => s + (e.baseAmount ?? e.amount));
    final totalSavings =
        savings.fold<double>(0, (s, sv) => s + sv.currentBalance);
    final totalInvestments =
        investments.fold<double>(0, (s, i) => s + i.currentValue);
    final totalBusinessRevenue =
        businesses.fold<double>(0, (s, b) => s + b.revenue);
    final totalBusinessExpenses =
        businesses.fold<double>(0, (s, b) => s + b.expenses);
    final totalBusinessProfit =
        businesses.fold<double>(0, (s, b) => s + b.profit);
    final totalCreditors =
        creditors.fold<double>(0, (s, c) => s + (c.amountOwed - c.amountPaid));
    final totalDebtors =
        debtors.fold<double>(0, (s, d) => s + (d.amountOwed - d.amountRepaid));

    _writeSheet(
      excel,
      'Summary',
      headers: ['Metric', 'Value'],
      rows: [
        ['Personal Income Total', totalIncome.toStringAsFixed(2)],
        ['Personal Expenses Total', totalExpenses.toStringAsFixed(2)],
        [
          'Net Personal Cash Flow',
          (totalIncome - totalExpenses).toStringAsFixed(2)
        ],
        ['', ''],
        ['Savings Total', totalSavings.toStringAsFixed(2)],
        ['Investments Total', totalInvestments.toStringAsFixed(2)],
        ['', ''],
        ['Business Revenue Total', totalBusinessRevenue.toStringAsFixed(2)],
        ['Business Expenses Total', totalBusinessExpenses.toStringAsFixed(2)],
        ['Business Profit Total', totalBusinessProfit.toStringAsFixed(2)],
        ['', ''],
        ['Outstanding Creditors', totalCreditors.toStringAsFixed(2)],
        ['Outstanding Debtors', totalDebtors.toStringAsFixed(2)],
        ['', ''],
        ['Export Date', DateTime.now().toIso8601String()],
        ['App Version', AppConstants.appVersion],
      ],
    );

    // Generate filename
    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final filename = 'ventures_export_$timestamp.xlsx';

    final dir = await getApplicationDocumentsDirectory();
    final saveDir = Directory(customPath ?? dir.path);
    if (!await saveDir.exists()) {
      await saveDir.create(recursive: true);
    }

    final file = File('${saveDir.path}/$filename');
    final bytes = excel.encode();
    if (bytes == null) throw Exception('Failed to encode Excel file');
    await file.writeAsBytes(bytes);

    return file.path;
  }

  /// Helper to write headers and data rows to a named sheet.
  static void _writeSheet(
    Excel excel,
    String sheetName, {
    required List<String> headers,
    required List<List<String>> rows,
  }) {
    final sheet = excel[sheetName];

    // Write headers at row 0
    for (var i = 0; i < headers.length; i++) {
      sheet
          .cell(CellIndex.indexByColumnRow(rowIndex: 0, columnIndex: i))
          .value = TextCellValue(headers[i]);
    }

    // Write data rows starting at row 1
    for (var row = 0; row < rows.length; row++) {
      final values = rows[row];
      for (var col = 0; col < values.length; col++) {
        sheet
            .cell(
                CellIndex.indexByColumnRow(rowIndex: row + 1, columnIndex: col))
            .value = TextCellValue(values[col]);
      }
    }
  }

  // Export to PDF — plain readable PDF, no encryption.
  static Future<String> _exportToPdf(
    List<Map<String, dynamic>> data,
    String filename,
    Directory saveDir,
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

    final file = File('${saveDir.path}/$filename.pdf');

    final bytes = await pdf.save();
    await file.writeAsBytes(bytes);

    return file.path;
  }

  // Import data from file
  static Future<bool> importData(String filePath) async {
    try {
      final file = File(filePath);

      if (filePath.endsWith('.csv')) {
        final raw = await file.readAsString();
        // New exports are plain CSV; still accept legacy encrypted files.
        String csvText = raw;
        if (!raw.contains(',')) {
          try {
            final key = await _getEncryptionKey();
            csvText = _decryptData(raw, key);
          } catch (_) {
            // Not a legacy encrypted file — treat the content as plain CSV.
          }
        }
        final rows = const CsvToListConverter().convert(csvText);
        if (rows.length < 2) return false;

        final headers = rows.first as List<dynamic>;
        final dataRows = rows.skip(1).toList();
        final db = DriftService.instance;
        final now = DateTime.now();

        await db.transaction(() async {
          for (final row in dataRows) {
            final rowList = row as List<dynamic>;
            final rowMap = <String, dynamic>{};
            for (int i = 0; i < headers.length; i++) {
              rowMap[headers[i].toString()] =
                  i < rowList.length ? rowList[i] : '';
            }

            if (rowMap.containsKey('type') &&
                rowMap.containsKey('date_earned')) {
              await _importIncomeRow(db, rowMap, now);
            } else if (rowMap.containsKey('category') &&
                rowMap.containsKey('date_spent')) {
              await _importExpenseRow(db, rowMap, now);
            }
          }
        });
        return true;
      } else if (filePath.endsWith('.xlsx')) {
        // Excel exports are already plain binary files.
        final excel = Excel.decodeBytes(await file.readAsBytes());
        final db = DriftService.instance;
        final now = DateTime.now();

        await db.transaction(() async {
          for (final sheet in excel.tables.entries) {
            final rows = sheet.value.rows;
            if (rows.isEmpty) continue;

            final headers = rows.first
                .map((cell) => cell?.value?.toString() ?? '')
                .toList();
            final dataRows = rows.skip(1);

            for (final row in dataRows) {
              final rowMap = <String, dynamic>{};
              for (int i = 0; i < headers.length; i++) {
                rowMap[headers[i]] =
                    i < row.length ? row[i]?.value?.toString() ?? '' : '';
              }

              if (rowMap.containsKey('type') &&
                  rowMap.containsKey('date_earned')) {
                await _importIncomeRow(db, rowMap, now);
              } else if (rowMap.containsKey('category') &&
                  rowMap.containsKey('date_spent')) {
                await _importExpenseRow(db, rowMap, now);
              }
            }
          }
        });
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Import error: $e');
      return false;
    }
  }

  static Future<void> _importIncomeRow(
      AppDatabase db, Map<String, dynamic> row, DateTime now) async {
    try {
      final dateStr = row['date'] ?? row['date_earned'] ?? '';
      final amount = double.tryParse(row['amount']?.toString() ?? '0') ?? 0;
      final description = row['description']?.toString() ?? 'Imported';
      final type = row['type']?.toString() ?? 'other';
      final status = row['status']?.toString() ?? 'received';
      final medium = row['medium']?.toString() ?? 'other';
      final currencyCode = row['currency_code']?.toString();
      final baseAmount = double.tryParse(row['base_amount']?.toString() ?? '');

      if (amount > 0 && dateStr.isNotEmpty) {
        await db.into(db.incomes).insert(
              IncomesCompanion.insert(
                dateEarned: DateTime.tryParse(dateStr) ?? now,
                amount: amount,
                currencyCode: currencyCode != null
                    ? drift.Value(currencyCode)
                    : const drift.Value.absent(),
                baseAmount: baseAmount != null
                    ? drift.Value(baseAmount)
                    : const drift.Value.absent(),
                description: description,
                type: type,
                status: status,
                medium: medium,
                tags: [],
                isRecurring: false,
                receiptPaths: [],
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    } catch (e) {
      debugPrint('Error importing income row: $e');
    }
  }

  static Future<void> _importExpenseRow(
      AppDatabase db, Map<String, dynamic> row, DateTime now) async {
    try {
      final dateStr = row['date'] ?? row['date_spent'] ?? '';
      final amount = double.tryParse(row['amount']?.toString() ?? '0') ?? 0;
      final description = row['description']?.toString() ?? 'Imported';
      final category = row['category']?.toString() ?? 'other';
      final method = row['method']?.toString() ?? 'cash';
      final currencyCode = row['currency_code']?.toString();
      final baseAmount = double.tryParse(row['base_amount']?.toString() ?? '');

      if (amount > 0 && dateStr.isNotEmpty) {
        await db.into(db.expenses).insert(
              ExpensesCompanion.insert(
                dateSpent: DateTime.tryParse(dateStr) ?? now,
                amount: amount,
                currencyCode: currencyCode != null
                    ? drift.Value(currencyCode)
                    : const drift.Value.absent(),
                baseAmount: baseAmount != null
                    ? drift.Value(baseAmount)
                    : const drift.Value.absent(),
                description: description,
                category: category,
                method: method,
                tags: [],
                isPlanned: false,
                isRecurring: false,
                receiptPaths: [],
                createdAt: now,
                updatedAt: now,
              ),
            );
      }
    } catch (e) {
      debugPrint('Error importing expense row: $e');
    }
  }

  // Backup all data including settings, PIN, and financial years
  static Future<String> backupData() async {
    final db = DriftService.instance;

    // Get real data from database
    final incomes = await db.select(db.incomes).get();
    final expenses = await db.select(db.expenses).get();
    final investments = await db.select(db.investments).get();
    final savings = await db.select(db.savingsAccounts).get();
    final creditors = await db.select(db.creditors).get();
    final debtors = await db.select(db.debtors).get();
    final notes = await db.select(db.planningNotes).get();
    final budgets = await db.select(db.budgets).get();
    final insights = await db.select(db.aIInsights).get();
    final transactions = await db.select(db.transactions).get();
    final financialYears = await db.select(db.financialYears).get();

    // Honest backup: serialize exactly what is in the database, even if empty.
    final allData = {
      'version': '1.0',
      'backup_date': DateTime.now().toIso8601String(),
      'app_version': AppConstants.appVersion,
      'is_sample_data': false,

      // Financial data
      'incomes': incomes,
      'expenses': expenses,
      'investments': investments,
      'savings': savings,
      'creditors': creditors,
      'debtors': debtors,
      'notes': notes,
      'budgets': budgets.isNotEmpty ? budgets : [],
      'insights': insights.isNotEmpty ? insights : [],
      'transactions': transactions.isNotEmpty ? transactions : [],

      // Financial years
      'financial_years': financialYears.isNotEmpty ? financialYears : [],

      // Settings (from secure storage) - using static methods
      'settings': {
        'selected_currency': await SecureStorageService.getSelectedCurrency(),
        'selected_theme': await SecureStorageService.getSelectedTheme(),
      },
    };

    final jsonString = jsonEncode(allData);

    // Save to app's external files directory (accessible and shareable)
    final dir = await getApplicationDocumentsDirectory();
    final timestamp =
        DateTime.now().toIso8601String().replaceAll(':', '-').split('.')[0];
    final fileName = 'ventures_backup_$timestamp.json';
    final file = File('${dir.path}/$fileName');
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
    await db.delete(db.transactionSplits).go();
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
    // Backups serialize camelCase (Drift toJson); CSV exports use snake_case.
    final currencyCode = map['currency_code'] ?? map['currencyCode'];
    final baseAmount = map['base_amount'] ?? map['baseAmount'];
    return IncomesCompanion.insert(
      dateEarned: DateTime.parse(map['date_earned'] as String),
      amount: map['amount'] as double,
      currencyCode: currencyCode != null
          ? drift.Value(currencyCode as String)
          : const drift.Value.absent(),
      baseAmount: baseAmount != null
          ? drift.Value((baseAmount as num).toDouble())
          : const drift.Value.absent(),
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
    final currencyCode = map['currency_code'] ?? map['currencyCode'];
    final baseAmount = map['base_amount'] ?? map['baseAmount'];
    return ExpensesCompanion.insert(
      dateSpent: DateTime.parse(map['date_spent'] as String),
      amount: map['amount'] as double,
      currencyCode: currencyCode != null
          ? drift.Value(currencyCode as String)
          : const drift.Value.absent(),
      baseAmount: baseAmount != null
          ? drift.Value((baseAmount as num).toDouble())
          : const drift.Value.absent(),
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
      description:
          map['description'] as String? ?? map['content'] as String? ?? '',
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
    debugPrint('File opened: $result');
  }

  // Open URL in browser
  static Future<void> openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Could not open URL: $url');
    }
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

  // Share backup file using share_plus
  static Future<void> shareBackupFile(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw Exception('Backup file not found at: $filePath');
    }

    final fileName = filePath.split('/').last;

    // Use file path based sharing which works better on Android
    await Share.shareXFiles(
      [XFile(filePath, mimeType: 'application/json')],
      subject: 'Ventures Backup',
      text:
          'Ventures Finance Backup - ${DateTime.now().toString().split(' ')[0]}',
    );
  }

  // Copy backup to Downloads folder for easier access
  static Future<String> copyToDownloads(String sourcePath) async {
    try {
      final sourceFile = File(sourcePath);
      if (!await sourceFile.exists()) {
        throw Exception('Source file not found');
      }

      // Use app's documents directory (no permission needed)
      final docsDir = await getApplicationDocumentsDirectory();
      final fileName = sourcePath.split('/').last;
      final destPath = '${docsDir.path}/$fileName';

      await sourceFile.copy(destPath);
      return destPath;
    } catch (e) {
      debugPrint('Error copying to downloads: $e');
      return sourcePath;
    }
  }

  // Export and email Excel file directly
  static Future<Map<String, dynamic>> exportAndEmail({
    required ExportFormat format,
    required ExportType type,
    required String recipientEmail,
  }) async {
    try {
      // Export the data first
      final filePath = await exportData(
        format: format,
        type: type,
      );

      final fileName = filePath.split('/').last;

      // For now, use share to open email apps
      // This will open a share dialog where user can choose email app
      await shareBackupFile(filePath);

      return {
        'success': true,
        'file_path': filePath,
        'file_name': fileName,
        'message':
            'File created. Share dialog opened to send to $recipientEmail',
      };
    } catch (e) {
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Get list of recent backup files
  static Future<List<String>> getBackupFiles() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final files = Directory(dir.path).listSync();
      return files
          .where((f) => f.path.endsWith('.json'))
          .map((f) => f.path)
          .toList()
        ..sort((a, b) => b.compareTo(a));
    } catch (e) {
      return [];
    }
  }

  // Pick a backup file using file picker and restore from it
  static Future<Map<String, dynamic>> pickAndRestoreData() async {
    try {
      // Use file picker to select the backup file
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: false,
        withReadStream: true,
      );

      if (result == null || result.files.isEmpty) {
        return {
          'success': false,
          'error': 'No file selected',
        };
      }

      final filePath = result.files.single.path;
      if (filePath == null) {
        return {
          'success': false,
          'error': 'Could not get file path',
        };
      }

      // Restore from the selected file
      return await restoreData(filePath);
    } catch (e) {
      debugPrint('Pick and restore error: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  // Import data from CSV file
  static Future<Map<String, dynamic>> importFromCsv() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return {
          'success': false,
          'error': 'No file selected',
          'message': 'No CSV file selected',
        };
      }

      final file = result.files.single;
      if (file.bytes == null) {
        return {
          'success': false,
          'error': 'Could not read file',
          'message': 'Failed to read CSV file',
        };
      }

      final csvString = utf8.decode(file.bytes!);
      final rows = const CsvToListConverter().convert(csvString);

      if (rows.isEmpty || rows.length < 2) {
        return {
          'success': false,
          'error': 'Empty CSV file',
          'message': 'CSV file has no data',
        };
      }

      final headers = rows.first as List<dynamic>;
      final dataRows = rows.skip(1).toList();
      final db = DriftService.instance;
      final now = DateTime.now();
      int importedCount = 0;
      int errorCount = 0;

      await db.transaction(() async {
        for (final row in dataRows) {
          final rowList = row as List<dynamic>;
          final rowMap = <String, dynamic>{};
          for (int i = 0; i < headers.length; i++) {
            rowMap[headers[i].toString()] =
                i < rowList.length ? rowList[i] : '';
          }

          try {
            if (rowMap.containsKey('type') ||
                rowMap.containsKey('income_stream_name')) {
              await _importIncomeRow(db, rowMap, now);
              importedCount++;
            } else if (rowMap.containsKey('category') &&
                rowMap.containsKey('method')) {
              await _importExpenseRow(db, rowMap, now);
              importedCount++;
            }
          } catch (e) {
            errorCount++;
            debugPrint('CSV import error for row: $e');
          }
        }
      });

      return {
        'success': true,
        'message':
            'Imported $importedCount rows${errorCount > 0 ? ', $errorCount errors' : ''}',
        'rows': importedCount,
        'errors': errorCount,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Import failed',
        'message': e.toString(),
      };
    }
  }

  // Import data from Excel file
  static Future<Map<String, dynamic>> importFromExcel() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) {
        return {
          'success': false,
          'error': 'No file selected',
          'message': 'No Excel file selected',
        };
      }

      final file = result.files.single;
      if (file.bytes == null) {
        return {
          'success': false,
          'error': 'Could not read file',
          'message': 'Failed to read Excel file',
        };
      }

      final excel = Excel.decodeBytes(file.bytes!);

      if (excel.tables.isEmpty) {
        return {
          'success': false,
          'error': 'Empty Excel file',
          'message': 'Excel file has no sheets',
        };
      }

      final db = DriftService.instance;
      final now = DateTime.now();
      int importedCount = 0;
      int errorCount = 0;

      await db.transaction(() async {
        for (final sheet in excel.tables.entries) {
          final rows = sheet.value.rows;
          if (rows.isEmpty || rows.length < 2) continue;

          final headers =
              rows.first.map((cell) => cell?.value?.toString() ?? '').toList();
          final dataRows = rows.skip(1);

          for (final row in dataRows) {
            final rowMap = <String, dynamic>{};
            for (int i = 0; i < headers.length; i++) {
              rowMap[headers[i]] =
                  i < row.length ? row[i]?.value?.toString() ?? '' : '';
            }

            try {
              if (rowMap.containsKey('type') ||
                  rowMap.containsKey('income_stream_name')) {
                await _importIncomeRow(db, rowMap, now);
                importedCount++;
              } else if (rowMap.containsKey('category') &&
                  rowMap.containsKey('method')) {
                await _importExpenseRow(db, rowMap, now);
                importedCount++;
              }
            } catch (e) {
              errorCount++;
              debugPrint('Excel import error for row: $e');
            }
          }
        }
      });

      return {
        'success': true,
        'message':
            'Imported $importedCount rows${errorCount > 0 ? ', $errorCount errors' : ''}',
        'rows': importedCount,
        'errors': errorCount,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Import failed',
        'message': e.toString(),
      };
    }
  }
}
