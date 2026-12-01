import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';
import 'dart:io';

import '../../core/constants/enums.dart';

part 'drift_service.g.dart';

/// Income Table
@DataClassName('IncomeData')
class Incomes extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  DateTimeColumn get dateEarned => dateTime()();
  DateTimeColumn get expectedDate => dateTime().nullable()();
  RealColumn get amount => real()(); // amount in [currencyCode] as entered

  // Base-currency (UGX) value captured at write time. null = legacy row whose
  // [amount] is already UGX; readers fall back to [amount] for those rows.
  RealColumn get baseAmount => real().nullable()();

  TextColumn get description => text()();

  TextColumn get type => text()(); // IncomeType enum as string
  TextColumn get status => text()(); // IncomeStatus enum as string

  TextColumn get incomeStreamName => text().nullable()();
  TextColumn get medium => text()(); // PaymentMedium enum as string
  TextColumn get accountReference => text().nullable()();
  TextColumn get transactionReference => text().nullable()();

  TextColumn get notes => text().nullable()();
  TextColumn get tags =>
      text().map(const TagConverter())(); // JSON encoded list

  BoolColumn get isRecurring => boolean()();
  IntColumn get recurringDay => integer().nullable()();
  TextColumn get recurringFrequency =>
      text().nullable()(); // RecurringFrequency enum as string

  TextColumn get receiptPaths =>
      text().map(const TagConverter())(); // JSON encoded list

  IntColumn get accountId => integer().nullable()(); // linked wallet/account

  // null = legacy row recorded in the base currency (UGX)
  TextColumn get currencyCode => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Expense Table
@DataClassName('ExpenseData')
class Expenses extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  DateTimeColumn get dateSpent => dateTime()();
  RealColumn get amount => real()(); // amount in [currencyCode] as entered

  // Base-currency (UGX) value captured at write time. null = legacy row whose
  // [amount] is already UGX; readers fall back to [amount] for those rows.
  RealColumn get baseAmount => real().nullable()();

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

  IntColumn get accountId => integer().nullable()(); // linked wallet/account

  // null = legacy row recorded in the base currency (UGX)
  TextColumn get currencyCode => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// One category allocation of a parent transaction. v9 introduces this for
/// expenses only, but [parentKind] keeps the door open for income splits.
/// [baseAmount] is captured at write time (like incomes/expenses) so reports
/// never have to convert on read; null means a legacy/identity UGX row.
@DataClassName('TransactionSplitData')
class TransactionSplits extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get parentKind =>
      text().withDefault(const Constant('expense'))(); // 'expense' for now

  IntColumn get parentId => integer()();

  RealColumn get amount => real()(); // amount in the parent's currency

  RealColumn get baseAmount => real().nullable()(); // UGX value at write time

  TextColumn get category => text()(); // ExpenseCategory enum as string
  TextColumn get subcategory => text().nullable()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
}

/// User-editable category (v10). [kind] is 'income' or 'expense'; a row with a
/// [parentId] is a sub-category. [name] is the value persisted in the
/// incomes.type / expenses.category columns — seeded rows keep the legacy enum
/// names so existing reports and the knownCategories fold are unaffected.
@DataClassName('CategoryData')
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get kind => text()(); // 'income' | 'expense'

  TextColumn get name => text()();

  IntColumn get parentId => integer().nullable()();

  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Cross-cutting label shared by income and expense transactions (v10).
@DataClassName('TagData')
class Tags extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().unique()();

  TextColumn get color => text().nullable()(); // optional hex colour

  DateTimeColumn get createdAt => dateTime()();
}

/// Many-to-many link between a transaction (income or expense) and a tag.
/// [parentKind] mirrors transaction_splits.parentKind so income links are
/// possible without a second link table.
@DataClassName('TransactionTagData')
class TransactionTags extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get parentKind => text()(); // 'income' | 'expense'

  IntColumn get parentId => integer()();

  IntColumn get tagId => integer()();

  DateTimeColumn get createdAt => dateTime()();
}

/// Investment Table
@DataClassName('InvestmentData')
class Investments extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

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
  TextColumn get interestFrequency =>
      text().nullable()(); // InterestFrequency enum as string

  TextColumn get notes => text().nullable()();
  TextColumn get documents => text().map(const TagConverter())();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Savings Account Table
@DataClassName('SavingsAccountData')
class SavingsAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  TextColumn get accountName => text()();
  TextColumn get type => text()(); // SavingsType enum as string
  TextColumn get accountNumber => text().nullable()();
  TextColumn get institution => text().nullable()();

  RealColumn get currentBalance => real()();
  RealColumn get targetAmount => real()();

  RealColumn get interestRate => real().nullable()();
  TextColumn get interestFrequency =>
      text().nullable()(); // InterestFrequency enum as string

  DateTimeColumn get openingDate => dateTime()();
  DateTimeColumn get maturityDate => dateTime().nullable()();

  TextColumn get status => text()
      .withDefault(const Constant('active'))(); // SavingsStatus enum as string
  BoolColumn get isActive => boolean()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Creditor Table (people you owe money - debts)
@DataClassName('CreditorData')
class Creditors extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  TextColumn get name => text()();
  TextColumn get contactInfo => text().nullable()();
  TextColumn get description => text().nullable()();

  RealColumn get amountOwed => real()();
  RealColumn get amountPaid => real()();

  DateTimeColumn get borrowDate => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();

  RealColumn get interestRate => real().nullable()();
  TextColumn get interestType =>
      text().nullable()(); // InterestType enum as string
  TextColumn get paymentFrequency =>
      text().nullable()(); // PaymentFrequency enum as string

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

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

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

/// Users Table (for multi-user account support)
@DataClassName('UserData')
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get email => text().unique()();
  TextColumn get name => text()();
  TextColumn get passwordHash => text()();
  TextColumn get passwordSalt => text()();

  TextColumn get avatarPath => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Business Table (for tracking separate business entities)
@DataClassName('BusinessData')
class Businesses extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user

  TextColumn get name => text()();
  TextColumn get type =>
      text()(); // BusinessType enum: retail, service, manufacturing, agriculture, other
  TextColumn get description => text().nullable()();

  // Financial tracking
  RealColumn get revenue => real().withDefault(const Constant(0))();
  RealColumn get expenses => real().withDefault(const Constant(0))();
  RealColumn get profit => real().withDefault(const Constant(0))();

  // Business details
  TextColumn get location => text().nullable()();
  TextColumn get contactInfo => text().nullable()();
  TextColumn get registrationNumber => text().nullable()();
  TextColumn get taxId => text().nullable()();

  // Status
  TextColumn get status => text().withDefault(
      const Constant('active'))(); // BusinessStatus: active, inactive, closed

  // Metadata
  TextColumn get notes => text().nullable()();
  TextColumn get tags => text().map(const TagConverter())();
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

  TextColumn get actions =>
      text().map(const TagConverter())(); // JSON encoded list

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

  TextColumn get status =>
      text()(); // FinancialYearStatus: active, closed, archived

  // Financial summary for the year
  RealColumn get totalIncome => real().withDefault(const Constant(0))();
  RealColumn get totalExpense => real().withDefault(const Constant(0))();
  RealColumn get netProfit => real().withDefault(const Constant(0))();

  // Metadata
  DateTimeColumn get closedAt =>
      dateTime().nullable()(); // When the year was closed
  TextColumn get closedBy => text().nullable()(); // User identifier or note
  TextColumn get notes =>
      text().nullable()(); // Any notes about the financial year

  // Encrypted data storage for closed years
  TextColumn get encryptedData =>
      text().nullable()(); // Encrypted JSON of all year data
  TextColumn get dataChecksum =>
      text().nullable()(); // For data integrity verification

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Net Worth History Table
/// Stores daily snapshots of net worth for trend analysis over time.
@DataClassName('NetWorthHistoryData')
class NetWorthHistory extends Table {
  IntColumn get id => integer().autoIncrement()();

  DateTimeColumn get snapshotDate =>
      dateTime()(); // The day this snapshot was taken
  RealColumn get totalAssets =>
      real().withDefault(const Constant(0))(); // savings + investments
  RealColumn get totalLiabilities =>
      real().withDefault(const Constant(0))(); // debts owed
  RealColumn get netWorth =>
      real().withDefault(const Constant(0))(); // assets - liabilities
  RealColumn get totalIncome =>
      real().withDefault(const Constant(0))(); // period income
  RealColumn get totalExpenses =>
      real().withDefault(const Constant(0))(); // period expenses
  RealColumn get savingsRate =>
      real().withDefault(const Constant(0))(); // % saved

  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business
  IntColumn get userId => integer().nullable()(); // for multi-user support

  DateTimeColumn get createdAt => dateTime()();
}

/// Transaction Rules Table
/// User-defined rules for auto-categorizing and tagging transactions.
@DataClassName('TransactionRuleData')
class TransactionRules extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text()(); // Rule name, e.g., "MTN Airtime"
  TextColumn get ruleType => text()(); // 'income' or 'expense'
  TextColumn get conditions => text()(); // JSON: [{field, operator, value}]
  TextColumn get actions =>
      text()(); // JSON: {category, subcategory, tags, description}
  IntColumn get priority =>
      integer().withDefault(const Constant(0))(); // higher = first
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  IntColumn get matchCount =>
      integer().withDefault(const Constant(0))(); // how many times matched
  DateTimeColumn get lastMatchedAt => dateTime().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Account / wallet table (cash, bank, mobile money, card, SACCO, ...).
/// Balances are derived from linked incomes, expenses and transfers — the
/// opening balance is the only stored amount.
@DataClassName('AccountData')
class Accounts extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  TextColumn get name => text()();
  TextColumn get type =>
      text()(); // cash, bank, MTN MoMo, Airtel Money, card, SACCO
  TextColumn get accountNumber => text().nullable()();
  TextColumn get institution => text().nullable()();
  TextColumn get currencyCode => text().withDefault(const Constant('UGX'))();

  RealColumn get openingBalance => real().withDefault(const Constant(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Money moved between two accounts. A transfer never changes income or
/// expense totals — it only moves money from [fromAccountId] to [toAccountId].
@DataClassName('TransferData')
class Transfers extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get userId => integer().nullable()(); // null = legacy/default user
  IntColumn get entityId =>
      integer().nullable()(); // null=personal, businessId=business

  IntColumn get fromAccountId => integer()();
  IntColumn get toAccountId => integer()();
  RealColumn get amount => real()();
  TextColumn get currencyCode => text().withDefault(const Constant('UGX'))();
  DateTimeColumn get transferDate => dateTime()();
  TextColumn get notes => text().nullable()();

  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
}

/// Manual exchange rates used to express foreign transactions in the base
/// currency (UGX). [rate] is the number of UGX units for one unit of the
/// foreign currency; UGX is always 1. No network lookups are performed.
@DataClassName('ExchangeRateData')
class ExchangeRates extends Table {
  TextColumn get currencyCode => text()(); // ISO code, e.g. USD, KES

  RealColumn get rate => real()(); // UGX per 1 unit of currencyCode

  DateTimeColumn get updatedAt => dateTime()(); // last manual edit

  @override
  Set<Column> get primaryKey => {currencyCode};
}

/// Main Database Class
@DriftDatabase(tables: [
  Users,
  Incomes,
  Expenses,
  TransactionSplits,
  Categories,
  Tags,
  TransactionTags,
  Investments,
  SavingsAccounts,
  Creditors,
  Debtors,
  Businesses,
  PlanningNotes,
  AIInsights,
  Transactions,
  Budgets,
  FinancialYears,
  NetWorthHistory,
  TransactionRules,
  Accounts,
  Transfers,
  ExchangeRates,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase(QueryExecutor e) : super(e);

  @override
  int get schemaVersion => 10;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        // Explicitly create all tables
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        if (from < 2) {
          await m.createTable(businesses);
        }
        if (from < 3) {
          await m.addColumn(incomes, incomes.entityId);
          await m.addColumn(expenses, expenses.entityId);
          await m.addColumn(investments, investments.entityId);
          await m.addColumn(savingsAccounts, savingsAccounts.entityId);
          await m.addColumn(creditors, creditors.entityId);
          await m.addColumn(debtors, debtors.entityId);
        }
        if (from < 4) {
          await m.createTable(users);
          await m.addColumn(incomes, incomes.userId);
          await m.addColumn(expenses, expenses.userId);
          await m.addColumn(investments, investments.userId);
          await m.addColumn(savingsAccounts, savingsAccounts.userId);
          await m.addColumn(creditors, creditors.userId);
          await m.addColumn(debtors, debtors.userId);
          await m.addColumn(businesses, businesses.userId);
        }
        if (from < 5) {
          await m.createTable(netWorthHistory);
          await m.createTable(transactionRules);
        }
        if (from < 6) {
          // Schema v6 is applied by DriftService.initialize()'s raw-SQL
          // bootstrap (see _createTablesIfNotExists / _addColumnIfNotExists).
          // That runs before Drift opens the database, so repeating the
          // CREATE TABLE / ADD COLUMN here would fail with duplicate column.
        }
        if (from < 7) {
          // Documented no-op. currency_code on incomes/expenses and the
          // exchange_rates table are created by the same raw-SQL bootstrap
          // in NativeDatabase.setup, before Drift opens the database.
          // Repeating DDL here would fail (duplicate column / table).
        }
        if (from < 8) {
          // Documented no-op. base_amount on incomes/expenses plus the legacy
          // backfill (base_amount = amount) are applied by the raw-SQL
          // bootstrap in NativeDatabase.setup, before Drift opens the
          // database. Repeating the ALTER here would fail (duplicate column).
        }
        if (from < 9) {
          // Documented no-op. transaction_splits is created by the raw-SQL
          // bootstrap in NativeDatabase.setup, which runs before Drift opens
          // the DB. Drift's onCreate never fires for this database, and
          // repeating CREATE TABLE here would fail (table already exists).
        }
        if (from < 10) {
          // Documented no-op. categories, tags and transaction_tags (plus the
          // first-boot enum seed) are created by the raw-SQL bootstrap in
          // NativeDatabase.setup before Drift opens the DB. onCreate never
          // fires here; repeating the DDL would fail (table already exists).
        }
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
  static File? _databaseFile;

  static AppDatabase get instance {
    if (_database == null) {
      throw StateError('Database not initialized. Call initialize() first.');
    }
    return _database!;
  }

  static bool get isInitialized => _initialized;

  /// Return the on-disk `File` backing the SQLite database.
  /// Throws [StateError] if [initialize] has not been called.
  static Future<File> getDatabaseFile() async {
    if (_databaseFile != null) return _databaseFile!;
    // Fallback: resolve the path the same way initialize() does.
    final dbFolder = await getApplicationDocumentsDirectory();
    return File(p.join(dbFolder.path, 'inome.db'));
  }

  static Future<void> initialize() async {
    if (_initialized) return;

    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'inome.db'));
    _databaseFile = file;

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

        // Add entity_id column to existing tables if not present (schema v3 migration)
        _addColumnIfNotExists(rawDatabase, 'incomes', 'entity_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'expenses', 'entity_id', 'INTEGER');
        _addColumnIfNotExists(
            rawDatabase, 'investments', 'entity_id', 'INTEGER');
        _addColumnIfNotExists(
            rawDatabase, 'savings_accounts', 'entity_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'creditors', 'entity_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'debtors', 'entity_id', 'INTEGER');

        // Create users table if not present (schema v4 migration)
        _createUsersTableIfNotExists(rawDatabase);

        // Add user_id column to existing tables if not present (schema v4 migration)
        _addColumnIfNotExists(rawDatabase, 'incomes', 'user_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'expenses', 'user_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'investments', 'user_id', 'INTEGER');
        _addColumnIfNotExists(
            rawDatabase, 'savings_accounts', 'user_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'creditors', 'user_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'debtors', 'user_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'businesses', 'user_id', 'INTEGER');

        // Add account_id column to existing tables if not present (schema v6 migration)
        _addColumnIfNotExists(rawDatabase, 'incomes', 'account_id', 'INTEGER');
        _addColumnIfNotExists(rawDatabase, 'expenses', 'account_id', 'INTEGER');

        // Schema v7: per-transaction currency + manual exchange rates.
        // This raw bootstrap runs before Drift opens the DB, so these are the
        // ONLY DDL statements for v7 — Drift's onUpgrade branch is a no-op.
        _addColumnIfNotExists(
            rawDatabase, 'incomes', 'currency_code', "TEXT DEFAULT 'UGX'");
        _addColumnIfNotExists(
            rawDatabase, 'expenses', 'currency_code', "TEXT DEFAULT 'UGX'");
        _createExchangeRatesTableIfNotExists(rawDatabase);

        // Schema v8: persisted base-currency amount, so aggregates never have
        // to convert on read. Existing rows predate multi-currency and are
        // therefore already UGX — backfill them once, before Drift opens.
        _addColumnIfNotExists(rawDatabase, 'incomes', 'base_amount', 'REAL');
        _addColumnIfNotExists(rawDatabase, 'expenses', 'base_amount', 'REAL');
        rawDatabase.execute(
            'UPDATE incomes SET base_amount = amount WHERE base_amount IS NULL');
        rawDatabase.execute(
            'UPDATE expenses SET base_amount = amount WHERE base_amount IS NULL');

        // Schema v9: category splits of a single payment. Created here — in
        // the raw bootstrap that runs before Drift opens the DB — so this is
        // the ONLY DDL for v9; the Drift onUpgrade branch is a no-op.
        _createTransactionSplitsTableIfNotExists(rawDatabase);

        // Schema v10: editable categories and cross-cutting tags. Same rule as
        // v6-v9 — DDL lives only in this raw bootstrap; the Drift onUpgrade
        // branch is a documented no-op and Drift's onCreate never fires.
        _createCategoriesAndTagsTablesIfNotExists(rawDatabase);
      },
    );

    _database = AppDatabase(nativeDb);
    _initialized = true;
  }

  static void _addColumnIfNotExists(
      dynamic rawDatabase, String table, String column, String type) {
    try {
      rawDatabase.execute('ALTER TABLE $table ADD COLUMN $column $type');
    } catch (_) {
      // Column already exists
    }
  }

  static void _createUsersTableIfNotExists(dynamic rawDatabase) {
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT NOT NULL UNIQUE,
          name TEXT NOT NULL,
          password_hash TEXT NOT NULL,
          password_salt TEXT NOT NULL,
          avatar_path TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {
      // Table already exists
    }
  }

  /// Schema v7: manual (never network-fetched) UGX rates.
  static void _createExchangeRatesTableIfNotExists(dynamic rawDatabase) {
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS exchange_rates (
          currency_code TEXT PRIMARY KEY,
          rate REAL NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {
      // Table already exists — nothing to do.
    }
  }

  /// Schema v9: one row per category allocation of a parent transaction.
  /// [created_at] is stored as an INTEGER (Drift DateTime convention).
  static void _createTransactionSplitsTableIfNotExists(dynamic rawDatabase) {
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS transaction_splits (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          parent_kind TEXT NOT NULL DEFAULT 'expense',
          parent_id INTEGER NOT NULL,
          amount REAL NOT NULL,
          base_amount REAL,
          category TEXT NOT NULL,
          subcategory TEXT,
          notes TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {
      // Table already exists — nothing to do.
    }
  }

  /// Schema v10: category tree, tag dictionary and their transaction links.
  /// [created_at]/[updated_at] are INTEGER (Drift DateTime convention).
  static void _createCategoriesAndTagsTablesIfNotExists(dynamic rawDatabase) {
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS categories (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          kind TEXT NOT NULL,
          name TEXT NOT NULL,
          parent_id INTEGER,
          is_active INTEGER NOT NULL DEFAULT 1,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS tags (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL UNIQUE,
          color TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS transaction_tags (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          parent_kind TEXT NOT NULL,
          parent_id INTEGER NOT NULL,
          tag_id INTEGER NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {
      // Tables already exist — nothing to do.
    }
    // v10 data fix: early builds seeded category timestamps in milliseconds,
    // but Drift's dateTime() column reads seconds. Anything above 1e11 is a
    // millisecond value (seconds stay ~1.8e9 for decades) — normalise once.
    try {
      // Normalise each column independently: an edited legacy row can have
      // ms created_at but already-correct seconds updated_at.
      rawDatabase.execute(
          'UPDATE categories SET '
          'created_at = CASE WHEN created_at > 100000000000 '
          'THEN created_at / 1000 ELSE created_at END, '
          'updated_at = CASE WHEN updated_at > 100000000000 '
          'THEN updated_at / 1000 ELSE updated_at END '
          'WHERE created_at > 100000000000 OR updated_at > 100000000000');
    } catch (_) {
      // Non-fatal; categories table may not exist yet on a fresh DB.
    }
    _seedDefaultCategoriesIfEmpty(rawDatabase);
  }

  /// First boot only: mirror the legacy enums into the editable category
  /// table. Names are the enum `.name` values (not display labels) so the
  /// values written to expenses.category / incomes.type stay identical to
  /// pre-v10 rows and the dashboard's knownCategories fold keeps working.
  static void _seedDefaultCategoriesIfEmpty(dynamic rawDatabase) {
    try {
      final count = rawDatabase
          .select('SELECT COUNT(*) AS count FROM categories')
          .first['count'] as int;
      if (count != 0) return;

      // Drift's dateTime() column stores seconds since epoch (it reads with
      // fromMillisecondsSinceEpoch(value * 1000)). Writing raw milliseconds
      // here yields year 58884 on read and breaks Sheets export.
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final statement = rawDatabase.prepare(
        'INSERT OR IGNORE INTO categories '
        '(kind, name, parent_id, is_active, created_at, updated_at) '
        'VALUES (?, ?, NULL, 1, ?, ?)',
      );
      for (final name in ExpenseCategory.values.map((e) => e.name)) {
        statement.execute(['expense', name, now, now]);
      }
      for (final name in IncomeType.values.map((e) => e.name)) {
        statement.execute(['income', name, now, now]);
      }
      statement.dispose();
    } catch (_) {
      // Seeding is best-effort; form sheets fall back to the enums anyway.
    }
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
          base_amount REAL,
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
          currency_code TEXT DEFAULT 'UGX',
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
          base_amount REAL,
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
          currency_code TEXT DEFAULT 'UGX',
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

    // Create accounts table (schema v6)
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS accounts (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER,
          entity_id INTEGER,
          name TEXT NOT NULL,
          type TEXT NOT NULL,
          account_number TEXT,
          institution TEXT,
          currency_code TEXT NOT NULL DEFAULT 'UGX',
          opening_balance REAL NOT NULL DEFAULT 0,
          is_active INTEGER NOT NULL DEFAULT 1,
          notes TEXT,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        )
      ''');
    } catch (_) {}

    // Create transfers table (schema v6) — never written to incomes/expenses
    try {
      rawDatabase.execute('''
        CREATE TABLE IF NOT EXISTS transfers (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER,
          entity_id INTEGER,
          from_account_id INTEGER NOT NULL,
          to_account_id INTEGER NOT NULL,
          amount REAL NOT NULL,
          currency_code TEXT NOT NULL DEFAULT 'UGX',
          transfer_date INTEGER NOT NULL,
          notes TEXT,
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
    // Keep _databaseFile so callers can still locate the file after close.
  }

  static Future<void> clearAll() async {
    await _database?.transaction(() async {
      await _database!.delete(_database!.incomes).go();
      await _database!.delete(_database!.expenses).go();
      await _database!.delete(_database!.transactionSplits).go();
      // v10: links first, then the dictionaries they point at.
      await _database!.delete(_database!.transactionTags).go();
      await _database!.delete(_database!.categories).go();
      await _database!.delete(_database!.tags).go();
      await _database!.delete(_database!.investments).go();
      await _database!.delete(_database!.savingsAccounts).go();
      await _database!.delete(_database!.creditors).go();
      await _database!.delete(_database!.debtors).go();
      await _database!.delete(_database!.businesses).go();
      await _database!.delete(_database!.planningNotes).go();
      await _database!.delete(_database!.aIInsights).go();
      await _database!.delete(_database!.transactions).go();
      await _database!.delete(_database!.budgets).go();
      await _database!.delete(_database!.financialYears).go();
      await _database!.delete(_database!.accounts).go();
      await _database!.delete(_database!.transfers).go();
      await _database!.delete(_database!.exchangeRates).go();
    });
  }

  static Future<Map<String, int>> getStatistics() async {
    if (!isInitialized) return {};

    return {
      'income': await _database!.incomes.count().getSingle(),
      'expense': await _database!.expenses.count().getSingle(),
      'transactionSplit':
          await _database!.transactionSplits.count().getSingle(),
      'category': await _database!.categories.count().getSingle(),
      'tag': await _database!.tags.count().getSingle(),
      'transactionTag': await _database!.transactionTags.count().getSingle(),
      'investment': await _database!.investments.count().getSingle(),
      'savings': await _database!.savingsAccounts.count().getSingle(),
      'creditor': await _database!.creditors.count().getSingle(),
      'debtor': await _database!.debtors.count().getSingle(),
      'business': await _database!.businesses.count().getSingle(),
      'note': await _database!.planningNotes.count().getSingle(),
      'insight': await _database!.aIInsights.count().getSingle(),
      'transaction': await _database!.transactions.count().getSingle(),
      'budget': await _database!.budgets.count().getSingle(),
      'financialYear': await _database!.financialYears.count().getSingle(),
      'account': await _database!.accounts.count().getSingle(),
      'transfer': await _database!.transfers.count().getSingle(),
      'exchangeRate': await _database!.exchangeRates.count().getSingle(),
    };
  }
}
