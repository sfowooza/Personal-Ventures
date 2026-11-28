import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../security/secure_storage_service.dart';
import '../../utils/secure_logger.dart';

/// Odoo 18 JSON-RPC service for cloud account login and bidirectional sync.
///
/// Uses standard Odoo JSON-RPC endpoints (/jsonrpc) with:
/// - common.authenticate for login
/// - object.execute_kw with search_read / create / write for CRUD
class OdooService {
  static OdooService? _instance;
  static OdooService get instance => _instance ??= OdooService._();

  OdooService._();

  static const String _odooUrlKey = 'odoo_url';
  static const String _odooDbKey = 'odoo_db';
  static const String _odooUsernameKey = 'odoo_username';
  static const String _odooUidKey = 'odoo_uid';
  static const String _odooApiKey = 'odoo_api_key';
  static const String _odooLastSyncKey = 'odoo_last_sync';

  String? _baseUrl;
  String? _database;
  String? _username;
  int? _uid;
  String? _apiKey;
  bool _isAuthenticated = false;

  bool get isAuthenticated => _isAuthenticated;
  String? get baseUrl => _baseUrl;
  String? get database => _database;
  String? get username => _username;
  int? get uid => _uid;

  Future<void> initialize() async {
    _baseUrl = await SecureStorageService().get(_odooUrlKey);
    _database = await SecureStorageService().get(_odooDbKey);
    _username = await SecureStorageService().get(_odooUsernameKey);
    _apiKey = await SecureStorageService().get(_odooApiKey);
    final uidStr = await SecureStorageService().get(_odooUidKey);

    if (uidStr != null) {
      _uid = int.tryParse(uidStr);
    }

    if (_baseUrl != null && _database != null && _uid != null) {
      _isAuthenticated = true;
      SecureLogger.debug('Odoo service initialized with stored session');
    }
  }

  Future<void> configure({
    required String url,
    required String database,
  }) async {
    _baseUrl = url.endsWith('/') ? url.substring(0, url.length - 1) : url;
    _database = database;

    await SecureStorageService().set(_odooUrlKey, _baseUrl!);
    await SecureStorageService().set(_odooDbKey, _database!);
  }

  Future<bool> login({
    required String username,
    required String passwordOrApiKey,
  }) async {
    if (_baseUrl == null || _database == null) {
      SecureLogger.error('Odoo not configured. Call configure() first.');
      return false;
    }

    try {
      final response = await http.post(
        Uri.parse('$_baseUrl/jsonrpc'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'jsonrpc': '2.0',
          'method': 'call',
          'params': {
            'service': 'common',
            'method': 'authenticate',
            'args': [_database, username, passwordOrApiKey, {}],
          },
        }),
      );

      if (response.statusCode == 200) {
        final result = jsonDecode(response.body);
        if (result['result'] != null && result['result'] is int) {
          _uid = result['result'] as int;
          _username = username;
          _apiKey = passwordOrApiKey;
          _isAuthenticated = true;

          await SecureStorageService().set(_odooUsernameKey, username);
          await SecureStorageService().set(_odooApiKey, passwordOrApiKey);
          await SecureStorageService().set(_odooUidKey, _uid.toString());

          SecureLogger.debug('Odoo login successful for user: $username');
          return true;
        }
      }
      SecureLogger.warning('Odoo login failed');
      return false;
    } catch (e) {
      SecureLogger.error('Odoo login error', error: e);
      return false;
    }
  }

  Future<void> logout() async {
    _uid = null;
    _username = null;
    _apiKey = null;
    _isAuthenticated = false;

    await SecureStorageService().delete(_odooUidKey);
    await SecureStorageService().delete(_odooUsernameKey);
    await SecureStorageService().delete(_odooApiKey);

    SecureLogger.debug('Odoo logout completed');
  }

  /// Execute a JSON-RPC call to Odoo via execute_kw
  Future<dynamic> _execute({
    required String model,
    required String method,
    List<dynamic>? args,
    Map<String, dynamic>? kwargs,
  }) async {
    if (!_isAuthenticated || _uid == null) {
      throw Exception('Not authenticated with Odoo');
    }

    final response = await http.post(
      Uri.parse('$_baseUrl/jsonrpc'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'jsonrpc': '2.0',
        'method': 'call',
        'params': {
          'service': 'object',
          'method': 'execute_kw',
          'args': [
            _database,
            _uid,
            _apiKey,
            model,
            method,
            args ?? [],
            kwargs ?? {},
          ],
        },
      }),
    );

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);
      if (result['error'] != null) {
        throw Exception(
            'Odoo error: ${result['error']['data']['message'] ?? result['error']}');
      }
      return result['result'];
    }
    throw Exception('HTTP ${response.statusCode}: ${response.body}');
  }

  /// Create or update a record by local_id using standard Odoo methods
  Future<int> _createOrUpdate({
    required String model,
    required int localId,
    required Map<String, dynamic> vals,
  }) async {
    // Search for existing record by local_id
    final existingIds = await _execute(
      model: model,
      method: 'search',
      args: [
        [
          ['local_id', '=', localId.toString()]
        ],
      ],
    ) as List<dynamic>;

    if (existingIds.isNotEmpty) {
      // Update existing record
      await _execute(
        model: model,
        method: 'write',
        args: [
          [existingIds.first],
          vals,
        ],
      );
      return existingIds.first as int;
    } else {
      // Create new record
      vals['local_id'] = localId.toString();
      final newId = await _execute(
        model: model,
        method: 'create',
        args: [vals],
      );
      return newId as int;
    }
  }

  // ==================== Push to Odoo ====================

  Future<Map<String, int>> pushAllToLocal() async {
    final results = <String, int>{};
    results['incomes'] = await _pushIncomes();
    results['expenses'] = await _pushExpenses();
    results['investments'] = await _pushInvestments();
    results['savings'] = await _pushSavings();
    results['creditors'] = await _pushCreditors();
    results['debtors'] = await _pushDebtors();
    results['businesses'] = await _pushBusinesses();

    await SecureStorageService().set(
      _odooLastSyncKey,
      DateTime.now().toUtc().toIso8601String(),
    );

    return results;
  }

  Future<int> _pushIncomes() async {
    try {
      final db = DriftService.instance;
      final incomes = await db.select(db.incomes).get();

      int count = 0;
      for (final income in incomes) {
        await _createOrUpdate(
          model: 'inome.income',
          localId: income.id,
          vals: {
            'name': income.description,
            'amount': income.baseAmount ?? income.amount,
            'category': income.type,
            'entity_id': income.entityId ?? false,
            'date': _toOdooDate(income.dateEarned),
            'expected_date': income.expectedDate != null
                ? _toOdooDate(income.expectedDate!)
                : false,
            'status': income.status,
            'income_stream_name': income.incomeStreamName ?? '',
            'medium': income.medium,
            'account_reference': income.accountReference ?? '',
            'transaction_reference': income.transactionReference ?? '',
            'notes': income.notes ?? '',
            'tags': (income.tags ?? []).join(','),
            'receipt_paths': (income.receiptPaths ?? []).join(','),
            'is_recurring': income.isRecurring,
            'recurring_day': income.recurringDay ?? 0,
            'recurring_period': income.recurringFrequency ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(income.createdAt),
            'updated_at': _toOdooDateTime(income.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing incomes to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushExpenses() async {
    try {
      final db = DriftService.instance;
      final expenses = await db.select(db.expenses).get();

      int count = 0;
      for (final expense in expenses) {
        await _createOrUpdate(
          model: 'inome.expense',
          localId: expense.id,
          vals: {
            'name': expense.description,
            'amount': expense.baseAmount ?? expense.amount,
            'category': expense.category,
            'entity_id': expense.entityId ?? false,
            'subcategory': expense.subcategory ?? '',
            'date': _toOdooDate(expense.dateSpent),
            'method': expense.method,
            'vendor': expense.vendor ?? '',
            'location': expense.location ?? '',
            'is_planned': expense.isPlanned,
            'budget_id': expense.budgetId ?? '',
            'notes': expense.notes ?? '',
            'tags': (expense.tags ?? []).join(','),
            'receipt_paths': (expense.receiptPaths ?? []).join(','),
            'is_recurring': expense.isRecurring,
            'recurring_day': expense.recurringDay ?? 0,
            'recurring_period': expense.recurringFrequency ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(expense.createdAt),
            'updated_at': _toOdooDateTime(expense.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing expenses to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushInvestments() async {
    try {
      final db = DriftService.instance;
      final investments = await db.select(db.investments).get();

      int count = 0;
      for (final inv in investments) {
        await _createOrUpdate(
          model: 'inome.investment',
          localId: inv.id,
          vals: {
            'name': inv.name,
            'amount': inv.initialInvestment,
            'category': inv.type,
            'entity_id': inv.entityId ?? false,
            'purchase_date': _toOdooDate(inv.startDate),
            'maturity_date': inv.maturityDate != null
                ? _toOdooDate(inv.maturityDate!)
                : false,
            'current_value': inv.currentValue,
            'expected_return': inv.expectedReturn ?? 0.0,
            'risk_level': inv.riskLevel,
            'status': inv.status,
            'institution': inv.institution ?? '',
            'account_number': inv.accountNumber ?? '',
            'interest_rate': inv.interestRate ?? 0.0,
            'interest_frequency': inv.interestFrequency ?? '',
            'documents': (inv.documents ?? []).join(','),
            'notes': inv.notes ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(inv.createdAt),
            'updated_at': _toOdooDateTime(inv.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing investments to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushSavings() async {
    try {
      final db = DriftService.instance;
      final savings = await db.select(db.savingsAccounts).get();

      int count = 0;
      for (final s in savings) {
        await _createOrUpdate(
          model: 'inome.savings',
          localId: s.id,
          vals: {
            'name': s.accountName,
            'type': s.type,
            'entity_id': s.entityId ?? false,
            'account_number': s.accountNumber ?? '',
            'institution': s.institution ?? '',
            'target_amount': s.targetAmount,
            'current_amount': s.currentBalance,
            'interest_rate': s.interestRate ?? 0.0,
            'interest_frequency': s.interestFrequency ?? '',
            'opening_date': _toOdooDate(s.openingDate),
            'target_date':
                s.maturityDate != null ? _toOdooDate(s.maturityDate!) : false,
            'status': s.status,
            'is_active': s.isActive,
            'notes': s.notes ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(s.createdAt),
            'updated_at': _toOdooDateTime(s.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing savings to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushCreditors() async {
    try {
      final db = DriftService.instance;
      final creditors = await db.select(db.creditors).get();

      int count = 0;
      for (final c in creditors) {
        await _createOrUpdate(
          model: 'inome.creditor',
          localId: c.id,
          vals: {
            'name': c.name,
            'contact_info': c.contactInfo ?? '',
            'entity_id': c.entityId ?? false,
            'description': c.description ?? '',
            'amount': c.amountOwed,
            'amount_paid': c.amountPaid,
            'borrow_date': _toOdooDate(c.borrowDate),
            'due_date': c.dueDate != null ? _toOdooDate(c.dueDate!) : false,
            'interest_rate': c.interestRate ?? 0.0,
            'interest_type': c.interestType ?? '',
            'payment_frequency': c.paymentFrequency ?? '',
            'installment_amount': c.installmentAmount ?? 0.0,
            'status': c.status,
            'documents': (c.documents ?? []).join(','),
            'notes': c.notes ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(c.createdAt),
            'updated_at': _toOdooDateTime(c.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing creditors to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushDebtors() async {
    try {
      final db = DriftService.instance;
      final debtors = await db.select(db.debtors).get();

      int count = 0;
      for (final d in debtors) {
        await _createOrUpdate(
          model: 'inome.debtor',
          localId: d.id,
          vals: {
            'name': d.name,
            'contact_info': d.contactInfo ?? '',
            'entity_id': d.entityId ?? false,
            'collateral': d.collateral ?? '',
            'description': d.description ?? '',
            'amount': d.amountOwed,
            'amount_repaid': d.amountRepaid,
            'lent_date': _toOdooDate(d.lentDate),
            'due_date':
                d.repaymentDate != null ? _toOdooDate(d.repaymentDate!) : false,
            'interest_rate': d.interestRate ?? 0.0,
            'interest_type': d.interestType ?? '',
            'payment_frequency': d.paymentFrequency ?? '',
            'installment_amount': d.installmentAmount ?? 0.0,
            'status': d.status,
            'documents': (d.documents ?? []).join(','),
            'notes': d.notes ?? '',
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(d.createdAt),
            'updated_at': _toOdooDateTime(d.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing debtors to Odoo', error: e);
      return 0;
    }
  }

  // ==================== Pull from Odoo ====================

  Future<Map<String, int>> pullAllFromOdoo() async {
    final results = <String, int>{};
    results['incomes'] = await _pullIncomes();
    results['expenses'] = await _pullExpenses();
    results['investments'] = await _pullInvestments();
    results['savings'] = await _pullSavings();
    results['creditors'] = await _pullCreditors();
    results['debtors'] = await _pullDebtors();
    results['businesses'] = await _pullBusinesses();

    await SecureStorageService().set(
      _odooLastSyncKey,
      DateTime.now().toUtc().toIso8601String(),
    );

    return results;
  }

  Future<int> _pullIncomes() async {
    try {
      final records = await _execute(
        model: 'inome.income',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'amount',
            'category',
            'date',
            'expected_date',
            'status',
            'income_stream_name',
            'medium',
            'account_reference',
            'transaction_reference',
            'notes',
            'tags',
            'receipt_paths',
            'is_recurring',
            'recurring_day',
            'recurring_period',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.incomes)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.incomes)..where((t) => t.id.equals(localId)))
                .write(IncomesCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              description: Value(_safeStr(r['name'])),
              amount: Value(_safeDouble(r['amount'])),
              type: Value(_safeStr(r['category'], 'other')),
              status: Value(_safeStr(r['status'], 'received')),
              medium: Value(_safeStr(r['medium'], 'cash')),
              incomeStreamName: Value(_safeStr(r['income_stream_name'])),
              accountReference: Value(_safeStr(r['account_reference'])),
              transactionReference: Value(_safeStr(r['transaction_reference'])),
              notes: Value(_safeStr(r['notes'])),
              isRecurring: Value(r['is_recurring'] ?? false),
              recurringDay: Value(_safeInt(r['recurring_day'])),
              recurringFrequency: Value(_safeStr(r['recurring_period'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db.into(db.incomes).insert(IncomesCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  dateEarned: r['date'] != null && r['date'] is! bool
                      ? DateTime.parse(r['date'])
                      : DateTime.now(),
                  amount: _safeDouble(r['amount']),
                  description: _safeStr(r['name']),
                  type: _safeStr(r['category'], 'other'),
                  status: _safeStr(r['status'], 'received'),
                  medium: _safeStr(r['medium'], 'cash'),
                  tags: _splitTags(r['tags']),
                  isRecurring: r['is_recurring'] ?? false,
                  receiptPaths: _splitTags(r['receipt_paths']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling incomes from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullExpenses() async {
    try {
      final records = await _execute(
        model: 'inome.expense',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'amount',
            'category',
            'subcategory',
            'date',
            'method',
            'vendor',
            'location',
            'is_planned',
            'budget_id',
            'notes',
            'tags',
            'receipt_paths',
            'is_recurring',
            'recurring_day',
            'recurring_period',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.expenses)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.expenses)..where((t) => t.id.equals(localId)))
                .write(ExpensesCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              description: Value(_safeStr(r['name'])),
              amount: Value(_safeDouble(r['amount'])),
              category: Value(_safeStr(r['category'], 'other')),
              subcategory: Value(_safeStr(r['subcategory'])),
              method: Value(_safeStr(r['method'], 'cash')),
              vendor: Value(_safeStr(r['vendor'])),
              location: Value(_safeStr(r['location'])),
              isPlanned: Value(r['is_planned'] ?? false),
              notes: Value(_safeStr(r['notes'])),
              isRecurring: Value(r['is_recurring'] ?? false),
              recurringDay: Value(_safeInt(r['recurring_day'])),
              recurringFrequency: Value(_safeStr(r['recurring_period'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db.into(db.expenses).insert(ExpensesCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  dateSpent: r['date'] != null && r['date'] is! bool
                      ? DateTime.parse(r['date'])
                      : DateTime.now(),
                  amount: _safeDouble(r['amount']),
                  description: _safeStr(r['name']),
                  category: _safeStr(r['category'], 'other'),
                  method: _safeStr(r['method'], 'cash'),
                  isPlanned: r['is_planned'] ?? false,
                  tags: _splitTags(r['tags']),
                  isRecurring: r['is_recurring'] ?? false,
                  receiptPaths: _splitTags(r['receipt_paths']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling expenses from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullInvestments() async {
    try {
      final records = await _execute(
        model: 'inome.investment',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'amount',
            'category',
            'purchase_date',
            'maturity_date',
            'current_value',
            'expected_return',
            'risk_level',
            'status',
            'institution',
            'account_number',
            'interest_rate',
            'interest_frequency',
            'documents',
            'notes',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.investments)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.investments)
                  ..where((t) => t.id.equals(localId)))
                .write(InvestmentsCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              name: Value(_safeStr(r['name'])),
              currentValue: Value(_safeDouble(r['current_value'])),
              riskLevel: Value(_safeStr(r['risk_level'], 'medium')),
              status: Value(_safeStr(r['status'], 'active')),
              notes: Value(_safeStr(r['notes'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db.into(db.investments).insert(InvestmentsCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  name: _safeStr(r['name']),
                  type: _safeStr(r['category'], 'other'),
                  startDate:
                      r['purchase_date'] != null && r['purchase_date'] is! bool
                          ? DateTime.parse(r['purchase_date'])
                          : DateTime.now(),
                  initialInvestment: _safeDouble(r['amount']),
                  currentValue: _safeDouble(r['current_value']),
                  riskLevel: _safeStr(r['risk_level'], 'medium'),
                  status: _safeStr(r['status'], 'active'),
                  documents: _splitTags(r['documents']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling investments from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullSavings() async {
    try {
      final records = await _execute(
        model: 'inome.savings',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'type',
            'account_number',
            'institution',
            'target_amount',
            'current_amount',
            'interest_rate',
            'interest_frequency',
            'opening_date',
            'target_date',
            'status',
            'is_active',
            'notes',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.savingsAccounts)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.savingsAccounts)
                  ..where((t) => t.id.equals(localId)))
                .write(SavingsAccountsCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              accountName: Value(_safeStr(r['name'])),
              currentBalance: Value(_safeDouble(r['current_amount'])),
              targetAmount: Value(_safeDouble(r['target_amount'])),
              notes: Value(_safeStr(r['notes'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db
                .into(db.savingsAccounts)
                .insert(SavingsAccountsCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  accountName: _safeStr(r['name']),
                  type: _safeStr(r['type'], 'other'),
                  currentBalance: _safeDouble(r['current_amount']),
                  targetAmount: _safeDouble(r['target_amount']),
                  openingDate:
                      r['opening_date'] != null && r['opening_date'] is! bool
                          ? DateTime.parse(r['opening_date'])
                          : DateTime.now(),
                  isActive: r['is_active'] ?? true,
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling savings from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullCreditors() async {
    try {
      final records = await _execute(
        model: 'inome.creditor',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'contact_info',
            'description',
            'amount',
            'amount_paid',
            'borrow_date',
            'due_date',
            'interest_rate',
            'interest_type',
            'payment_frequency',
            'installment_amount',
            'status',
            'documents',
            'notes',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.creditors)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.creditors)..where((t) => t.id.equals(localId)))
                .write(CreditorsCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              name: Value(_safeStr(r['name'])),
              amountOwed: Value(_safeDouble(r['amount'])),
              amountPaid: Value(_safeDouble(r['amount_paid'])),
              status: Value(_safeStr(r['status'], 'active')),
              notes: Value(_safeStr(r['notes'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db.into(db.creditors).insert(CreditorsCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  name: _safeStr(r['name']),
                  amountOwed: _safeDouble(r['amount']),
                  amountPaid: _safeDouble(r['amount_paid']),
                  borrowDate:
                      r['borrow_date'] != null && r['borrow_date'] is! bool
                          ? DateTime.parse(r['borrow_date'])
                          : DateTime.now(),
                  status: _safeStr(r['status'], 'active'),
                  documents: _splitTags(r['documents']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling creditors from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullDebtors() async {
    try {
      final records = await _execute(
        model: 'inome.debtor',
        method: 'search_read',
        args: [
          [],
          [
            'local_id',
            'name',
            'contact_info',
            'collateral',
            'description',
            'amount',
            'amount_repaid',
            'lent_date',
            'due_date',
            'interest_rate',
            'interest_type',
            'payment_frequency',
            'installment_amount',
            'status',
            'documents',
            'notes',
            'entity_id',
            'created_at',
            'updated_at'
          ],
        ],
      ) as List<dynamic>;

      final db = DriftService.instance;
      int count = 0;
      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localId = int.tryParse(r['local_id']?.toString() ?? '');

        if (localId != null) {
          final existing = await (db.select(db.debtors)
                ..where((t) => t.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await (db.update(db.debtors)..where((t) => t.id.equals(localId)))
                .write(DebtorsCompanion(
              entityId: r['entity_id'] != null && r['entity_id'] != false
                  ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                  : const Value.absent(),
              name: Value(_safeStr(r['name'])),
              amountOwed: Value(_safeDouble(r['amount'])),
              amountRepaid: Value(_safeDouble(r['amount_repaid'])),
              status: Value(_safeStr(r['status'], 'active')),
              notes: Value(_safeStr(r['notes'])),
              updatedAt: Value(DateTime.now()),
            ));
          } else {
            await db.into(db.debtors).insert(DebtorsCompanion.insert(
                  entityId: r['entity_id'] != null && r['entity_id'] != false
                      ? Value(int.tryParse(r['entity_id'].toString()) ?? 0)
                      : const Value.absent(),
                  name: _safeStr(r['name']),
                  amountOwed: _safeDouble(r['amount']),
                  amountRepaid: _safeDouble(r['amount_repaid']),
                  lentDate: r['lent_date'] != null && r['lent_date'] is! bool
                      ? DateTime.parse(r['lent_date'])
                      : DateTime.now(),
                  status: _safeStr(r['status'], 'active'),
                  documents: _splitTags(r['documents']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
          count++;
        }
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling debtors from Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pushBusinesses() async {
    try {
      final db = DriftService.instance;
      final businesses = await db.select(db.businesses).get();

      int count = 0;
      for (final b in businesses) {
        await _createOrUpdate(
          model: 'inome.business',
          localId: b.id,
          vals: {
            'name': b.name,
            'type': b.type,
            'description': b.description ?? '',
            'revenue': b.revenue,
            'expenses': b.expenses,
            'profit': b.profit,
            'location': b.location ?? '',
            'contact_info': b.contactInfo ?? '',
            'registration_number': b.registrationNumber ?? '',
            'tax_id': b.taxId ?? '',
            'status': b.status,
            'notes': b.notes ?? '',
            'tags': b.tags.join(','),
            'documents': b.documents.join(','),
            'user_email': _username ?? '',
            'created_at': _toOdooDateTime(b.createdAt),
            'updated_at': _toOdooDateTime(b.updatedAt),
          },
        );
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pushing businesses to Odoo', error: e);
      return 0;
    }
  }

  Future<int> _pullBusinesses() async {
    try {
      final db = DriftService.instance;
      final results = await _execute(
        model: 'inome.business',
        method: 'search_read',
        args: [
          [
            ['user_email', '=', _username ?? '']
          ],
          [
            'name',
            'type',
            'description',
            'revenue',
            'expenses',
            'profit',
            'location',
            'contact_info',
            'registration_number',
            'tax_id',
            'status',
            'notes',
            'tags',
            'documents',
            'created_at',
            'updated_at',
            'local_id',
          ],
        ],
      );

      final records = results as List;
      int count = 0;

      for (final record in records) {
        final r = record as Map<String, dynamic>;
        final localIdStr = r['local_id']?.toString();
        final localId = localIdStr != null && localIdStr.isNotEmpty
            ? int.tryParse(localIdStr)
            : null;

        if (localId != null) {
          final existing = await (db.select(db.businesses)
                ..where((tbl) => tbl.id.equals(localId)))
              .getSingleOrNull();

          if (existing != null) {
            await db.update(db.businesses).replace(BusinessData(
                  id: existing.id,
                  name: _safeStr(r['name']),
                  type: _safeStr(r['type'], 'other'),
                  description: _safeStr(r['description']),
                  revenue: _safeDouble(r['revenue']),
                  expenses: _safeDouble(r['expenses']),
                  profit: _safeDouble(r['profit']),
                  location: _safeStr(r['location']),
                  contactInfo: _safeStr(r['contact_info']),
                  registrationNumber: _safeStr(r['registration_number']),
                  taxId: _safeStr(r['tax_id']),
                  status: _safeStr(r['status'], 'active'),
                  notes: _safeStr(r['notes']),
                  tags: _splitTags(r['tags']),
                  documents: _splitTags(r['documents']),
                  createdAt: existing.createdAt,
                  updatedAt: DateTime.now(),
                ));
          } else {
            await db.into(db.businesses).insert(BusinessesCompanion.insert(
                  name: _safeStr(r['name']),
                  type: _safeStr(r['type'], 'other'),
                  description: Value(_safeStr(r['description'])),
                  revenue: Value(_safeDouble(r['revenue'])),
                  expenses: Value(_safeDouble(r['expenses'])),
                  profit: Value(_safeDouble(r['profit'])),
                  location: Value(_safeStr(r['location'])),
                  contactInfo: Value(_safeStr(r['contact_info'])),
                  registrationNumber: Value(_safeStr(r['registration_number'])),
                  taxId: Value(_safeStr(r['tax_id'])),
                  status: Value(_safeStr(r['status'], 'active')),
                  notes: Value(_safeStr(r['notes'])),
                  tags: _splitTags(r['tags']),
                  documents: _splitTags(r['documents']),
                  createdAt: DateTime.now(),
                  updatedAt: DateTime.now(),
                ));
          }
        } else {
          await db.into(db.businesses).insert(BusinessesCompanion.insert(
                name: _safeStr(r['name']),
                type: _safeStr(r['type'], 'other'),
                description: Value(_safeStr(r['description'])),
                revenue: Value(_safeDouble(r['revenue'])),
                expenses: Value(_safeDouble(r['expenses'])),
                profit: Value(_safeDouble(r['profit'])),
                location: Value(_safeStr(r['location'])),
                contactInfo: Value(_safeStr(r['contact_info'])),
                registrationNumber: Value(_safeStr(r['registration_number'])),
                taxId: Value(_safeStr(r['tax_id'])),
                status: Value(_safeStr(r['status'], 'active')),
                notes: Value(_safeStr(r['notes'])),
                tags: _splitTags(r['tags']),
                documents: _splitTags(r['documents']),
                createdAt: DateTime.now(),
                updatedAt: DateTime.now(),
              ));
        }
        count++;
      }
      return count;
    } catch (e) {
      SecureLogger.error('Error pulling businesses from Odoo', error: e);
      return 0;
    }
  }

  // ==================== Single Record Push (Immediate Sync) ====================

  /// Push a single business to Odoo immediately after create/update.
  Future<bool> pushSingleBusiness(int businessId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final b = await (db.select(db.businesses)
            ..where((tbl) => tbl.id.equals(businessId)))
          .getSingleOrNull();
      if (b == null) return false;

      await _createOrUpdate(
        model: 'inome.business',
        localId: b.id,
        vals: {
          'name': b.name,
          'type': b.type,
          'description': b.description ?? '',
          'revenue': b.revenue,
          'expenses': b.expenses,
          'profit': b.profit,
          'location': b.location ?? '',
          'contact_info': b.contactInfo ?? '',
          'registration_number': b.registrationNumber ?? '',
          'tax_id': b.taxId ?? '',
          'status': b.status,
          'notes': b.notes ?? '',
          'tags': b.tags.join(','),
          'documents': b.documents.join(','),
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(b.createdAt),
          'updated_at': _toOdooDateTime(b.updatedAt),
        },
      );
      SecureLogger.debug('Pushed business ${b.name} (id=$businessId) to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single business to Odoo', error: e);
      return false;
    }
  }

  /// Delete a single business from Odoo by local_id.
  /// Called after a business is deleted locally.
  /// Also unlinks (sets entity_id=False) all linked records on Odoo.
  Future<bool> deleteSingleBusiness(int businessId) async {
    if (!_isAuthenticated) return false;
    try {
      // Find the Odoo record by local_id
      final existingIds = await _execute(
        model: 'inome.business',
        method: 'search',
        args: [
          [
            ['local_id', '=', businessId.toString()]
          ],
        ],
      ) as List<dynamic>;

      if (existingIds.isEmpty) {
        SecureLogger.debug(
            'Business $businessId not found on Odoo, skipping delete');
        return true; // Nothing to delete — not an error
      }

      final odooId = existingIds.first as int;

      // Unlink all linked records on Odoo (set entity_id=False, business_id=False)
      // This prevents orphaned entity_id references on the Odoo side
      for (final model in [
        'inome.income',
        'inome.expense',
        'inome.investment',
        'inome.savings',
        'inome.creditor',
        'inome.debtor',
      ]) {
        try {
          final linkedIds = await _execute(
            model: model,
            method: 'search',
            args: [
              [
                ['entity_id', '=', businessId]
              ],
            ],
          ) as List<dynamic>;
          if (linkedIds.isNotEmpty) {
            await _execute(
              model: model,
              method: 'write',
              args: [
                linkedIds.cast<int>(),
                {'entity_id': false, 'business_id': false},
              ],
            );
          }
        } catch (e) {
          SecureLogger.warning(
              'Failed to unlink $model records for business $businessId: $e');
        }
      }

      // Delete the business record from Odoo
      await _execute(
        model: 'inome.business',
        method: 'unlink',
        args: [
          [odooId],
        ],
      );
      SecureLogger.debug('Deleted business $businessId from Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error deleting single business from Odoo', error: e);
      return false;
    }
  }

  /// Push all transactions linked to a specific business (entityId) to Odoo.
  Future<Map<String, int>> pushBusinessTransactions(int entityId) async {
    final results = <String, int>{};
    if (!_isAuthenticated) return results;
    try {
      final db = DriftService.instance;

      // Push incomes for this business
      final incomes = await (db.select(db.incomes)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int incomeCount = 0;
      for (final income in incomes) {
        try {
          await _createOrUpdate(
            model: 'inome.income',
            localId: income.id,
            vals: {
              'name': income.description,
              'amount': income.baseAmount ?? income.amount,
              'category': income.type,
              'entity_id': income.entityId ?? false,
              'date': _toOdooDate(income.dateEarned),
              'expected_date': income.expectedDate != null
                  ? _toOdooDate(income.expectedDate!)
                  : false,
              'status': income.status,
              'income_stream_name': income.incomeStreamName ?? '',
              'medium': income.medium,
              'account_reference': income.accountReference ?? '',
              'transaction_reference': income.transactionReference ?? '',
              'notes': income.notes ?? '',
              'tags': (income.tags ?? []).join(','),
              'receipt_paths': (income.receiptPaths ?? []).join(','),
              'is_recurring': income.isRecurring,
              'recurring_day': income.recurringDay ?? 0,
              'recurring_period': income.recurringFrequency ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(income.createdAt),
              'updated_at': _toOdooDateTime(income.updatedAt),
            },
          );
          incomeCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing income ${income.id} for business $entityId',
              error: e);
        }
      }
      results['incomes'] = incomeCount;

      // Push expenses for this business
      final expenses = await (db.select(db.expenses)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int expenseCount = 0;
      for (final expense in expenses) {
        try {
          await _createOrUpdate(
            model: 'inome.expense',
            localId: expense.id,
            vals: {
              'name': expense.description,
              'amount': expense.baseAmount ?? expense.amount,
              'category': expense.category,
              'entity_id': expense.entityId ?? false,
              'subcategory': expense.subcategory ?? '',
              'date': _toOdooDate(expense.dateSpent),
              'method': expense.method,
              'vendor': expense.vendor ?? '',
              'location': expense.location ?? '',
              'is_planned': expense.isPlanned,
              'budget_id': expense.budgetId ?? '',
              'notes': expense.notes ?? '',
              'tags': (expense.tags ?? []).join(','),
              'receipt_paths': (expense.receiptPaths ?? []).join(','),
              'is_recurring': expense.isRecurring,
              'recurring_day': expense.recurringDay ?? 0,
              'recurring_period': expense.recurringFrequency ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(expense.createdAt),
              'updated_at': _toOdooDateTime(expense.updatedAt),
            },
          );
          expenseCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing expense ${expense.id} for business $entityId',
              error: e);
        }
      }
      results['expenses'] = expenseCount;

      // Push creditors for this business
      final creditors = await (db.select(db.creditors)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int creditorCount = 0;
      for (final c in creditors) {
        try {
          await _createOrUpdate(
            model: 'inome.creditor',
            localId: c.id,
            vals: {
              'name': c.name,
              'contact_info': c.contactInfo ?? '',
              'entity_id': c.entityId ?? false,
              'description': c.description ?? '',
              'amount': c.amountOwed,
              'amount_paid': c.amountPaid,
              'borrow_date': _toOdooDate(c.borrowDate),
              'due_date': c.dueDate != null ? _toOdooDate(c.dueDate!) : false,
              'interest_rate': c.interestRate ?? 0.0,
              'interest_type': c.interestType ?? '',
              'payment_frequency': c.paymentFrequency ?? '',
              'installment_amount': c.installmentAmount ?? 0.0,
              'status': c.status,
              'documents': (c.documents ?? []).join(','),
              'notes': c.notes ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(c.createdAt),
              'updated_at': _toOdooDateTime(c.updatedAt),
            },
          );
          creditorCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing creditor ${c.id} for business $entityId',
              error: e);
        }
      }
      results['creditors'] = creditorCount;

      // Push debtors for this business
      final debtors = await (db.select(db.debtors)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int debtorCount = 0;
      for (final d in debtors) {
        try {
          await _createOrUpdate(
            model: 'inome.debtor',
            localId: d.id,
            vals: {
              'name': d.name,
              'contact_info': d.contactInfo ?? '',
              'entity_id': d.entityId ?? false,
              'collateral': d.collateral ?? '',
              'description': d.description ?? '',
              'amount': d.amountOwed,
              'amount_repaid': d.amountRepaid,
              'lent_date': _toOdooDate(d.lentDate),
              'due_date': d.repaymentDate != null
                  ? _toOdooDate(d.repaymentDate!)
                  : false,
              'interest_rate': d.interestRate ?? 0.0,
              'interest_type': d.interestType ?? '',
              'payment_frequency': d.paymentFrequency ?? '',
              'installment_amount': d.installmentAmount ?? 0.0,
              'status': d.status,
              'documents': (d.documents ?? []).join(','),
              'notes': d.notes ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(d.createdAt),
              'updated_at': _toOdooDateTime(d.updatedAt),
            },
          );
          debtorCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing debtor ${d.id} for business $entityId',
              error: e);
        }
      }
      results['debtors'] = debtorCount;

      // Push investments for this business
      final investments = await (db.select(db.investments)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int investmentCount = 0;
      for (final inv in investments) {
        try {
          await _createOrUpdate(
            model: 'inome.investment',
            localId: inv.id,
            vals: {
              'name': inv.name,
              'amount': inv.initialInvestment,
              'category': inv.type,
              'entity_id': inv.entityId ?? false,
              'purchase_date': _toOdooDate(inv.startDate),
              'maturity_date': inv.maturityDate != null
                  ? _toOdooDate(inv.maturityDate!)
                  : false,
              'current_value': inv.currentValue,
              'expected_return': inv.expectedReturn ?? 0.0,
              'risk_level': inv.riskLevel,
              'status': inv.status,
              'institution': inv.institution ?? '',
              'account_number': inv.accountNumber ?? '',
              'interest_rate': inv.interestRate ?? 0.0,
              'interest_frequency': inv.interestFrequency ?? '',
              'documents': (inv.documents ?? []).join(','),
              'notes': inv.notes ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(inv.createdAt),
              'updated_at': _toOdooDateTime(inv.updatedAt),
            },
          );
          investmentCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing investment ${inv.id} for business $entityId',
              error: e);
        }
      }
      results['investments'] = investmentCount;

      // Push savings for this business
      final savings = await (db.select(db.savingsAccounts)
            ..where((t) => t.entityId.equals(entityId)))
          .get();
      int savingsCount = 0;
      for (final s in savings) {
        try {
          await _createOrUpdate(
            model: 'inome.savings',
            localId: s.id,
            vals: {
              'name': s.accountName,
              'type': s.type,
              'entity_id': s.entityId ?? false,
              'account_number': s.accountNumber ?? '',
              'institution': s.institution ?? '',
              'target_amount': s.targetAmount,
              'current_amount': s.currentBalance,
              'interest_rate': s.interestRate ?? 0.0,
              'interest_frequency': s.interestFrequency ?? '',
              'opening_date': _toOdooDate(s.openingDate),
              'target_date':
                  s.maturityDate != null ? _toOdooDate(s.maturityDate!) : false,
              'status': s.status,
              'is_active': s.isActive,
              'notes': s.notes ?? '',
              'user_email': _username ?? '',
              'created_at': _toOdooDateTime(s.createdAt),
              'updated_at': _toOdooDateTime(s.updatedAt),
            },
          );
          savingsCount++;
        } catch (e) {
          SecureLogger.error(
              'Error pushing savings ${s.id} for business $entityId',
              error: e);
        }
      }
      results['savings'] = savingsCount;

      SecureLogger.debug(
          'Pushed business transactions for entity $entityId: $results');
      return results;
    } catch (e) {
      SecureLogger.error(
          'Error pushing business transactions for entity $entityId',
          error: e);
      return results;
    }
  }

  /// Push a single income to Odoo immediately after create/update.
  Future<bool> pushSingleIncome(int incomeId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final income = await (db.select(db.incomes)
            ..where((t) => t.id.equals(incomeId)))
          .getSingleOrNull();
      if (income == null) return false;

      await _createOrUpdate(
        model: 'inome.income',
        localId: income.id,
        vals: {
          'name': income.description,
          'amount': income.baseAmount ?? income.amount,
          'category': income.type,
          'entity_id': income.entityId ?? false,
          'date': _toOdooDate(income.dateEarned),
          'expected_date': income.expectedDate != null
              ? _toOdooDate(income.expectedDate!)
              : false,
          'status': income.status,
          'income_stream_name': income.incomeStreamName ?? '',
          'medium': income.medium,
          'account_reference': income.accountReference ?? '',
          'transaction_reference': income.transactionReference ?? '',
          'notes': income.notes ?? '',
          'tags': (income.tags ?? []).join(','),
          'receipt_paths': (income.receiptPaths ?? []).join(','),
          'is_recurring': income.isRecurring,
          'recurring_day': income.recurringDay ?? 0,
          'recurring_period': income.recurringFrequency ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(income.createdAt),
          'updated_at': _toOdooDateTime(income.updatedAt),
        },
      );
      SecureLogger.debug('Pushed income id=$incomeId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single income to Odoo', error: e);
      return false;
    }
  }

  /// Push a single expense to Odoo immediately after create/update.
  Future<bool> pushSingleExpense(int expenseId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final expense = await (db.select(db.expenses)
            ..where((t) => t.id.equals(expenseId)))
          .getSingleOrNull();
      if (expense == null) return false;

      await _createOrUpdate(
        model: 'inome.expense',
        localId: expense.id,
        vals: {
          'name': expense.description,
          'amount': expense.baseAmount ?? expense.amount,
          'category': expense.category,
          'entity_id': expense.entityId ?? false,
          'subcategory': expense.subcategory ?? '',
          'date': _toOdooDate(expense.dateSpent),
          'method': expense.method,
          'vendor': expense.vendor ?? '',
          'location': expense.location ?? '',
          'is_planned': expense.isPlanned,
          'budget_id': expense.budgetId ?? '',
          'notes': expense.notes ?? '',
          'tags': (expense.tags ?? []).join(','),
          'receipt_paths': (expense.receiptPaths ?? []).join(','),
          'is_recurring': expense.isRecurring,
          'recurring_day': expense.recurringDay ?? 0,
          'recurring_period': expense.recurringFrequency ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(expense.createdAt),
          'updated_at': _toOdooDateTime(expense.updatedAt),
        },
      );
      SecureLogger.debug('Pushed expense id=$expenseId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single expense to Odoo', error: e);
      return false;
    }
  }

  /// Push a single investment to Odoo immediately after create/update.
  Future<bool> pushSingleInvestment(int investmentId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final inv = await (db.select(db.investments)
            ..where((t) => t.id.equals(investmentId)))
          .getSingleOrNull();
      if (inv == null) return false;

      await _createOrUpdate(
        model: 'inome.investment',
        localId: inv.id,
        vals: {
          'name': inv.name,
          'amount': inv.initialInvestment,
          'category': inv.type,
          'entity_id': inv.entityId ?? false,
          'purchase_date': _toOdooDate(inv.startDate),
          'maturity_date':
              inv.maturityDate != null ? _toOdooDate(inv.maturityDate!) : false,
          'current_value': inv.currentValue,
          'expected_return': inv.expectedReturn ?? 0.0,
          'risk_level': inv.riskLevel,
          'status': inv.status,
          'institution': inv.institution ?? '',
          'account_number': inv.accountNumber ?? '',
          'interest_rate': inv.interestRate ?? 0.0,
          'interest_frequency': inv.interestFrequency ?? '',
          'documents': (inv.documents ?? []).join(','),
          'notes': inv.notes ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(inv.createdAt),
          'updated_at': _toOdooDateTime(inv.updatedAt),
        },
      );
      SecureLogger.debug('Pushed investment id=$investmentId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single investment to Odoo', error: e);
      return false;
    }
  }

  /// Push a single savings account to Odoo immediately after create/update.
  Future<bool> pushSingleSavings(int savingsId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final s = await (db.select(db.savingsAccounts)
            ..where((t) => t.id.equals(savingsId)))
          .getSingleOrNull();
      if (s == null) return false;

      await _createOrUpdate(
        model: 'inome.savings',
        localId: s.id,
        vals: {
          'name': s.accountName,
          'type': s.type,
          'entity_id': s.entityId ?? false,
          'account_number': s.accountNumber ?? '',
          'institution': s.institution ?? '',
          'target_amount': s.targetAmount,
          'current_amount': s.currentBalance,
          'interest_rate': s.interestRate ?? 0.0,
          'interest_frequency': s.interestFrequency ?? '',
          'opening_date': _toOdooDate(s.openingDate),
          'target_date':
              s.maturityDate != null ? _toOdooDate(s.maturityDate!) : false,
          'status': s.status,
          'is_active': s.isActive,
          'notes': s.notes ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(s.createdAt),
          'updated_at': _toOdooDateTime(s.updatedAt),
        },
      );
      SecureLogger.debug('Pushed savings id=$savingsId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single savings to Odoo', error: e);
      return false;
    }
  }

  /// Push a single creditor to Odoo immediately after create/update.
  Future<bool> pushSingleCreditor(int creditorId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final c = await (db.select(db.creditors)
            ..where((t) => t.id.equals(creditorId)))
          .getSingleOrNull();
      if (c == null) return false;

      await _createOrUpdate(
        model: 'inome.creditor',
        localId: c.id,
        vals: {
          'name': c.name,
          'contact_info': c.contactInfo ?? '',
          'entity_id': c.entityId ?? false,
          'description': c.description ?? '',
          'amount': c.amountOwed,
          'amount_paid': c.amountPaid,
          'borrow_date': _toOdooDate(c.borrowDate),
          'due_date': c.dueDate != null ? _toOdooDate(c.dueDate!) : false,
          'interest_rate': c.interestRate ?? 0.0,
          'interest_type': c.interestType ?? '',
          'payment_frequency': c.paymentFrequency ?? '',
          'installment_amount': c.installmentAmount ?? 0.0,
          'status': c.status,
          'documents': (c.documents ?? []).join(','),
          'notes': c.notes ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(c.createdAt),
          'updated_at': _toOdooDateTime(c.updatedAt),
        },
      );
      SecureLogger.debug('Pushed creditor id=$creditorId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single creditor to Odoo', error: e);
      return false;
    }
  }

  /// Push a single debtor to Odoo immediately after create/update.
  Future<bool> pushSingleDebtor(int debtorId) async {
    if (!_isAuthenticated) return false;
    try {
      final db = DriftService.instance;
      final d = await (db.select(db.debtors)
            ..where((t) => t.id.equals(debtorId)))
          .getSingleOrNull();
      if (d == null) return false;

      await _createOrUpdate(
        model: 'inome.debtor',
        localId: d.id,
        vals: {
          'name': d.name,
          'contact_info': d.contactInfo ?? '',
          'entity_id': d.entityId ?? false,
          'collateral': d.collateral ?? '',
          'description': d.description ?? '',
          'amount': d.amountOwed,
          'amount_repaid': d.amountRepaid,
          'lent_date': _toOdooDate(d.lentDate),
          'due_date':
              d.repaymentDate != null ? _toOdooDate(d.repaymentDate!) : false,
          'interest_rate': d.interestRate ?? 0.0,
          'interest_type': d.interestType ?? '',
          'payment_frequency': d.paymentFrequency ?? '',
          'installment_amount': d.installmentAmount ?? 0.0,
          'status': d.status,
          'documents': (d.documents ?? []).join(','),
          'notes': d.notes ?? '',
          'user_email': _username ?? '',
          'created_at': _toOdooDateTime(d.createdAt),
          'updated_at': _toOdooDateTime(d.updatedAt),
        },
      );
      SecureLogger.debug('Pushed debtor id=$debtorId to Odoo');
      return true;
    } catch (e) {
      SecureLogger.error('Error pushing single debtor to Odoo', error: e);
      return false;
    }
  }

  // ==================== Full Bidirectional Sync ====================

  Future<Map<String, dynamic>> fullSync() async {
    if (!_isAuthenticated) {
      return {'success': false, 'error': 'Not authenticated with Odoo'};
    }

    try {
      SecureLogger.debug('Starting full Odoo sync...');

      final pushResults = await pushAllToLocal();
      SecureLogger.debug('Push complete: $pushResults');

      final pullResults = await pullAllFromOdoo();
      SecureLogger.debug('Pull complete: $pullResults');

      return {
        'success': true,
        'pushed': pushResults,
        'pulled': pullResults,
        'sync_time': DateTime.now().toIso8601String(),
      };
    } catch (e) {
      SecureLogger.error('Full sync error', error: e);
      return {'success': false, 'error': e.toString()};
    }
  }

  Future<DateTime?> getLastSyncTime() async {
    final value = await SecureStorageService().get(_odooLastSyncKey);
    if (value == null) return null;
    try {
      return DateTime.parse(value);
    } catch (e) {
      return null;
    }
  }

  Future<bool> isConfigured() async {
    final url = await SecureStorageService().get(_odooUrlKey);
    final db = await SecureStorageService().get(_odooDbKey);
    return url != null && db != null;
  }

  /// Convert DateTime to Odoo date string (YYYY-MM-DD)
  String _toOdooDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  /// Convert DateTime to Odoo datetime string (YYYY-MM-DD HH:MM:SS)
  String _toOdooDateTime(DateTime dt) {
    return '${_toOdooDate(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}:${dt.second.toString().padLeft(2, '0')}';
  }

  /// Convert Odoo value (false/null for empty Char) to safe string
  String _safeStr(dynamic value, [String fallback = '']) {
    if (value == null || value is bool) return fallback;
    return value.toString();
  }

  /// Convert Odoo value to safe double
  double _safeDouble(dynamic value, [double fallback = 0.0]) {
    if (value == null || value is bool) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  /// Convert Odoo value to safe int
  int _safeInt(dynamic value, [int fallback = 0]) {
    if (value == null || value is bool) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  /// Split Odoo comma-separated string into List<String>
  List<String> _splitTags(dynamic value) {
    if (value == null || value is bool) return <String>[];
    final str = value.toString();
    if (str.isEmpty) return <String>[];
    return str.split(',').where((s) => s.isNotEmpty).toList();
  }

  // ============================================================
  // Real-time sync: lightweight change detection + incremental pull
  // ============================================================

  /// Check if any records changed on Odoo since the last sync.
  ///
  /// Calls the lightweight `/inome/sync/check` endpoint which returns
  /// the latest `updated_at` per model. Returns a map with:
  /// - `has_changes`: whether any model has newer records
  /// - `models`: map of model name -> latest updated_at string
  /// - `changed_models`: list of model names that changed
  Future<Map<String, dynamic>> checkForChanges() async {
    if (!_isAuthenticated || _baseUrl == null || _database == null) {
      return {'has_changes': false, 'changed_models': <String>[]};
    }

    try {
      final lastSync = await getLastSyncTime();
      final sinceStr = lastSync?.toUtc().toIso8601String() ?? '';

      final response = await http
          .post(
            Uri.parse('$_baseUrl/inome/sync/check'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'db': _database,
              'login': _username,
              'password': _apiKey,
              'since': sinceStr,
              'user_email': _username,
            }),
          )
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final models = data['models'] as Map<String, dynamic>? ?? {};
        final changedModels = <String>[];

        if (lastSync != null) {
          for (final entry in models.entries) {
            if (entry.value != null) {
              final modelTime = DateTime.tryParse(entry.value.toString());
              if (modelTime != null && modelTime.isAfter(lastSync)) {
                changedModels.add(entry.key);
              }
            }
          }
        } else {
          // No last sync — all models with data are "changed"
          for (final entry in models.entries) {
            if (entry.value != null) {
              changedModels.add(entry.key);
            }
          }
        }

        return {
          'has_changes': changedModels.isNotEmpty,
          'changed_models': changedModels,
          'models': models,
          'server_time': data['server_time'],
        };
      }
    } catch (e) {
      SecureLogger.error('Error checking for changes', error: e);
    }

    return {'has_changes': false, 'changed_models': <String>[]};
  }

  /// Pull only changed records from Odoo since the last sync.
  ///
  /// Uses the `/inome/sync/changes` endpoint to detect which models changed,
  /// then reuses the existing `_pull*` methods to fetch the full data for
  /// only those models. This avoids duplicating upsert logic and keeps
  /// the incremental sync compatible with the Drift schema.
  Future<Map<String, int>> pullChanges() async {
    final results = <String, int>{
      'incomes': 0,
      'expenses': 0,
      'investments': 0,
      'savings': 0,
      'creditors': 0,
      'debtors': 0,
      'businesses': 0,
    };

    if (!_isAuthenticated || _baseUrl == null || _database == null) {
      return results;
    }

    try {
      final check = await checkForChanges();
      final changedModels = check['changed_models'] as List<String>? ?? [];

      if (changedModels.isEmpty) {
        SecureLogger.debug('No changes detected — skipping pull');
        return results;
      }

      SecureLogger.debug('Changed models: $changedModels');

      // Only pull the models that have changes
      if (changedModels.contains('inome.income')) {
        results['incomes'] = await _pullIncomes();
      }
      if (changedModels.contains('inome.expense')) {
        results['expenses'] = await _pullExpenses();
      }
      if (changedModels.contains('inome.investment')) {
        results['investments'] = await _pullInvestments();
      }
      if (changedModels.contains('inome.savings')) {
        results['savings'] = await _pullSavings();
      }
      if (changedModels.contains('inome.creditor')) {
        results['creditors'] = await _pullCreditors();
      }
      if (changedModels.contains('inome.debtor')) {
        results['debtors'] = await _pullDebtors();
      }
      if (changedModels.contains('inome.business')) {
        results['businesses'] = await _pullBusinesses();
      }

      await SecureStorageService().set(
        _odooLastSyncKey,
        DateTime.now().toUtc().toIso8601String(),
      );

      SecureLogger.debug('Incremental pull complete: $results');
      return results;
    } catch (e) {
      SecureLogger.error('Error pulling changes, falling back to full pull',
          error: e);
      return pullAllFromOdoo();
    }
  }

  /// Lightweight incremental sync: check + pull only if changed.
  ///
  /// Returns true if any data was pulled, false if no changes.
  Future<bool> syncIfChanged() async {
    final check = await checkForChanges();
    if (check['has_changes'] == true) {
      SecureLogger.debug('Changes detected, pulling incremental updates...');
      await pullChanges();
      return true;
    }
    return false;
  }
}
