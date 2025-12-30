import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';
import 'dart:io';

part 'drift_service.g.dart';

/// Income Table
@DataClassName('IncomeData')
class Incomes extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get dateEarned => dateTime()();
  DateTimeColumn get expectedDate => dateTime().nullable()();
  RealColumn get amount => real()();
  TextColumn get description => text()();

  TextColumn get type => text()(); // IncomeType enum as string
  TextColumn get status => text()(); // IncomeStatus enum as string

  TextColumn get incomeStreamName => text().nullable()();
  TextColumn get medium => text()(); // PaymentMedium enum as string
  TextColumn get accountReference => text().nullable()();
  TextColumn get transactionReference => text().nullable()();

  TextColumn get notes => text().nullable()();
  TextColumn get tags => text().map(const TagConverter())(); // JSON encoded list

  BoolColumn get isRecurring => boolean()();
  IntColumn get recurringDay => integer().nullable()();
  TextColumn get recurringFrequency => text().nullable()(); // RecurringFrequency enum as string

  TextColumn get receiptPaths => text().map(const TagConverter())(); // JSON encoded list

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Expense Table
@DataClassName('ExpenseData')
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get dateSpent => dateTime()();
  RealColumn get amount => real()();
  TextColumn get description => text()();

  TextColumn get category => text()(); // ExpenseCategory enum as string
  TextColumn get subcategory => text().nullable()();

  TextColumn get method => text()(); // PaymentMethod enum as string
  TextColumn get vendor => text().nullable()();
  TextColumn get location => text().nullable()();

  BoolColumn get isPlanned => boolean()();
  TextColumn get budgetId => text().nullable()();

  TextColumn get notes => text().nullable()();
  TextColumn get tags => text().map(const TagConverter())();
  BoolColumn get isRecurring => boolean()();
  IntColumn get recurringDay => integer().nullable()();
  TextColumn get recurringFrequency => text().nullable()();

  TextColumn get receiptPaths => text().map(const TagConverter())();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Investment Table
@DataClassName('InvestmentData')
class Investments extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();
  TextColumn get type => text()(); // InvestmentType enum as string
  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get maturityDate => dateTime().nullable()();

  RealColumn get initialInvestment => real()();
  RealColumn get currentValue => real()();
  RealColumn get expectedReturn => real().nullable()();

  TextColumn get riskLevel => text()(); // RiskLevel enum as string
  TextColumn get status => text()(); // InvestmentStatus enum as string

  TextColumn get institution => text().nullable()();
  TextColumn get accountNumber => text().nullable()();
  RealColumn get interestRate => real().nullable()();
  TextColumn get interestFrequency => text().nullable()(); // InterestFrequency enum as string

  TextColumn get notes => text().nullable()();
  TextColumn get documents => text().map(const TagConverter())();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Savings Account Table
@DataClassName('SavingsAccountData')
class SavingsAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get accountName => text()();
  TextColumn get type => text()(); // SavingsType enum as string
  TextColumn get accountNumber => text().nullable()();
  TextColumn get institution => text().nullable()();

  RealColumn get currentBalance => real()();
  RealColumn get targetAmount => real()();

  RealColumn get interestRate => real().nullable()();
  TextColumn get interestFrequency => text().nullable()(); // InterestFrequency enum as string

  DateTimeColumn get openingDate => dateTime()();
  DateTimeColumn get maturityDate => dateTime().nullable()();

  TextColumn get status => text().withDefault(const Constant('active'))(); // SavingsStatus enum as string
  BoolColumn get isActive => boolean()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Creditor Table (people you owe money - debts)
@DataClassName('CreditorData')
class Creditors extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();
  TextColumn get contactInfo => text().nullable()();
  TextColumn get description => text().nullable()();

  RealColumn get amountOwed => real()();
  RealColumn get amountPaid => real()();

  DateTimeColumn get borrowDate => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();

  RealColumn get interestRate => real().nullable()();
  TextColumn get interestType => text().nullable()(); // InterestType enum as string
  TextColumn get paymentFrequency => text().nullable()(); // PaymentFrequency enum as string

  RealColumn get installmentAmount => real().nullable()();
  TextColumn get status => text()(); // DebtStatus enum as string

  TextColumn get notes => text().nullable()();
  TextColumn get documents => text().map(const TagConverter())();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Debtor Table (people who owe you money)
@DataClassName('DebtorData')
class Debtors extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();
  TextColumn get contactInfo => text().nullable()();
  TextColumn get collateral => text().nullable()();
  TextColumn get description => text().nullable()();

  RealColumn get amountOwed => real()();
  RealColumn get amountRepaid => real()();

  DateTimeColumn get lentDate => dateTime()();
  DateTimeColumn get repaymentDate => dateTime().nullable()();

  RealColumn get interestRate => real().nullable()();
  TextColumn get interestType => text().nullable()();
  TextColumn get paymentFrequency => text().nullable()();

  RealColumn get installmentAmount => real().nullable()();
  TextColumn get status => text()(); // DebtStatus enum as string

  TextColumn get notes => text().nullable()();
  TextColumn get documents => text().map(const TagConverter())();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Planning Notes Table
@DataClassName('PlanningNoteData')
class PlanningNotes extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get title => text()();
  TextColumn get content => text()();
  TextColumn get category => text()(); // NoteCategory enum as string

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  TextColumn get tags => text().map(const TagConverter())();
  BoolColumn get isCompleted => boolean()();
  IntColumn get priority => integer().nullable()(); // Priority enum as int

  TextColumn get entityType => text().nullable()(); // EntityType enum as string
  TextColumn get entityId => text().nullable()();
}

/// AI Insights Table
@DataClassName('AIInsightData')
class AIInsights extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get generatedAt => dateTime()();
  DateTimeColumn get expiresAt => dateTime().nullable()();

  TextColumn get type => text()(); // InsightType enum as string
  TextColumn get title => text()();
  TextColumn get description => text()();

  RealColumn get impactAmount => real().nullable()();
  IntColumn get priority => integer().nullable()(); // Priority enum as int

  BoolColumn get isRead => boolean()();
  BoolColumn get isActioned => boolean()();

  TextColumn get actions => text().map(const TagConverter())(); // JSON encoded list

  DateTimeColumn get createdAt => dateTime()();
}

/// Transactions Table (for transaction history)
@DataClassName('TransactionData')
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get date => dateTime()();
  RealColumn get amount => real()();
  TextColumn get description => text()();

  TextColumn get type => text()(); // TransactionType enum as string
  TextColumn get category => text().nullable()(); // Optional category reference

  TextColumn get parentEntityId => text().nullable()();
  TextColumn get entityType => text().nullable()(); // EntityType enum as string

  TextColumn get reference => text().nullable()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
}

/// Budget Table
@DataClassName('BudgetData')
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()();
  TextColumn get category => text()(); // ExpenseCategory enum as string

  RealColumn get amount => real()();
  RealColumn get spent => real()();

  RealColumn get alertThreshold => real().withDefault(const Constant(80))();

  DateTimeColumn get startDate => dateTime()();
  DateTimeColumn get endDate => dateTime()();

  TextColumn get period => text()(); // BudgetPeriod enum as string

  BoolColumn get isActive => boolean()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Financial Years Table
/// Stores user-defined financial years with their status and metadata
@DataClassName('FinancialYearData')
class FinancialYears extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()(); // e.g., "FY 2024", "2023-2024"
  TextColumn get description => text().nullable()(); // Optional description

  DateTimeColumn get startDate => dateTime()(); // Year start date
  DateTimeColumn get endDate => dateTime()(); // Year end date

  TextColumn get status => text()(); // FinancialYearStatus: active, closed, archived

  // Financial summary for the year
  RealColumn get totalIncome => real().withDefault(const Constant(0))();
  RealColumn get totalExpense => real().withDefault(const Constant(0))();
  RealColumn get netProfit => real().withDefault(const Constant(0))();

  // Metadata
  DateTimeColumn get closedAt => dateTime().nullable()(); // When the year was closed
  TextColumn get closedBy => text().nullable()(); // User identifier or note
  TextColumn get notes => text().nullable()(); // Any notes about the financial year

  // Encrypted data storage for closed years
  TextColumn get encryptedData => text().nullable()(); // Encrypted JSON of all year data
  TextColumn get dataChecksum => text().nullable()(); // For data integrity verification

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Main Database Class
@DriftDatabase(tables: [
  Incomes,
  Expenses,
  Investments,
  SavingsAccounts,
  Creditors,
  Debtors,
  PlanningNotes,
  AIInsights,
  Transactions,
  Budgets,
  FinancialYears,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        // Explicitly create all tables
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Handle migrations when schema version changes
      },
    );
  }
}

/// Tag Converter for JSON encoding/decoding lists
class TagConverter extends TypeConverter<List<String>, String> {
  const TagConverter();

  @override
  List<String> fromSql(String fromDb) {
    if (fromDb.isEmpty) return [];
    return fromDb.split(',');
  }

  @override
  String toSql(List<String> value) {
    return value.join(',');
  }
}

/// Database Service
class DriftService {
  static AppDatabase? _database;
  static bool _initialized = false;

  static AppDatabase get instance {
    if (_database == null) {
      throw StateError('Database not initialized. Call initialize() first.');
    }
    return _database!;
  }

  static bool get isInitialized => _initialized;

  static Future<void> initialize() async {
    if (_initialized) return;

    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'inome.db'));

    // Create a NativeDatabase that opens immediately
    final nativeDb = NativeDatabase(
      file,
      setup: (rawDatabase) {
        // Apply SQLite optimizations
        rawDatabase.execute('PRAGMA foreign_keys = ON');
        rawDatabase.execute('PRAGMA journal_mode = WAL');
        rawDatabase.execute('PRAGMA synchronous = NORMAL');

        // Create tables if they don't exist (manual approach since Drift's onCreate isn't being triggered)
        _createTablesIfNotExists(rawDatabase);
      },
    );

    _database = AppDatabase(nativeDb);
    _initialized = true;
  }

  static void _createTablesIfNotExists(dynamic rawDatabase) {
    // Create savings_accounts table
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS savings_accounts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          account_name TEXT NOT NULL,
          type TEXT NOT NULL,
          account_number TEXT,
          institution TEXT,
          current_balance REAL NOT NULL DEFAULT 0,
          target_amount REAL NOT NULL DEFAULT 0,
          interest_rate REAL,
          interest_frequency TEXT,
          opening_date INTEGER NOT NULL,
          maturity_date INTEGER,
          status TEXT NOT NULL DEFAULT 'active',
          is_active INTEGER NOT NULL DEFAULT 1,
          notes TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create investments table
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS investments (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          start_date INTEGER NOT NULL,
          maturity_date INTEGER,
          initial_investment REAL NOT NULL,
          current_value REAL NOT NULL,
          expected_return REAL,
          risk_level TEXT NOT NULL,
          status TEXT NOT NULL,
          institution TEXT,
          account_number TEXT,
          interest_rate REAL,
          interest_frequency TEXT,
          notes TEXT,
          documents TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create incomes table (needed for dashboard)
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS incomes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date_earned INTEGER NOT NULL,
          expected_date INTEGER,
          amount REAL NOT NULL,
          description TEXT NOT NULL,
          type TEXT NOT NULL,
          status TEXT NOT NULL,
          income_stream_name TEXT,
          medium TEXT NOT NULL,
          account_reference TEXT,
          transaction_reference TEXT,
          notes TEXT,
          tags TEXT NOT NULL DEFAULT '',
          is_recurring INTEGER NOT NULL DEFAULT 0,
          recurring_day INTEGER,
          recurring_frequency TEXT,
          receipt_paths TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create expenses table (needed for dashboard)
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS expenses (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date_spent INTEGER NOT NULL,
          amount REAL NOT NULL,
          description TEXT NOT NULL,
          category TEXT NOT NULL,
          subcategory TEXT,
          method TEXT NOT NULL,
          vendor TEXT,
          location TEXT,
          is_planned INTEGER NOT NULL DEFAULT 0,
          budget_id TEXT,
          notes TEXT,
          tags TEXT NOT NULL DEFAULT '',
          is_recurring INTEGER NOT NULL DEFAULT 0,
          recurring_day INTEGER,
          recurring_frequency TEXT,
          receipt_paths TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create transactions table (for general transaction tracking)
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          date INTEGER NOT NULL,
          amount REAL NOT NULL,
          description TEXT NOT NULL,
          type TEXT NOT NULL,
          category TEXT,
          parent_entity_id TEXT,
          entity_type TEXT,
          reference TEXT,
          notes TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create financial_years table
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS financial_years (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          description TEXT,
          start_date INTEGER NOT NULL,
          end_date INTEGER NOT NULL,
          status TEXT NOT NULL,
          total_income REAL NOT NULL DEFAULT 0,
          total_expense REAL NOT NULL DEFAULT 0,
          net_profit REAL NOT NULL DEFAULT 0,
          closed_at INTEGER,
          closed_by TEXT,
          notes TEXT,
          encrypted_data TEXT,
          data_checksum TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}
  }

  static Future<void> close() async {
    await _database?.close();
    _database = null;
    _initialized = false;
  }

  static Future<void> clearAll() async {
    await _database?.transaction(() async {
      await _database!.delete(_database!.incomes).go();
      await _database!.delete(_database!.expenses).go();
      await _database!.delete(_database!.investments).go();
      await _database!.delete(_database!.savingsAccounts).go();
      await _database!.delete(_database!.creditors).go();
      await _database!.delete(_database!.debtors).go();
      await _database!.delete(_database!.planningNotes).go();
      await _database!.delete(_database!.aIInsights).go();
      await _database!.delete(_database!.transactions).go();
      await _database!.delete(_database!.budgets).go();
      await _database!.delete(_database!.financialYears).go();
    });
  }

  static Future<Map<String, int>> getStatistics() async {
    if (!isInitialized) return {};

    return {
      'income': await _database!.incomes.count().getSingle(),
      'expense': await _database!.expenses.count().getSingle(),
      'investment': await _database!.investments.count().getSingle(),
      'savings': await _database!.savingsAccounts.count().getSingle(),
      'creditor': await _database!.creditors.count().getSingle(),
      'debtor': await _database!.debtors.count().getSingle(),
      'note': await _database!.planningNotes.count().getSingle(),
      'insight': await _database!.aIInsights.count().getSingle(),
      'transaction': await _database!.transactions.count().getSingle(),
      'budget': await _database!.budgets.count().getSingle(),
      'financialYear': await _database!.financialYears.count().getSingle(),
    };
  }
}
