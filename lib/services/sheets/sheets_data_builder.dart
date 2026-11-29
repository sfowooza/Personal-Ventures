import 'package:personal_ventures/services/database/drift_service.dart';

import 'sheets_scope.dart';

/// A single key/value row for the synthetic `SyncMeta` tab.
class SheetKeyValue {
  final String key;
  final String value;

  const SheetKeyValue(this.key, this.value);
}

/// Immutable snapshot of every Drift table the exporter reads.
///
/// Keeping this as plain data (rather than reading the database inside the
/// builder) makes scoping and column layout fully unit-testable. Tables that
/// carry an integer `entityId` are filtered here; NULL means Personal.
class SheetsDataSnapshot {
  final List<IncomeData> incomes;
  final List<ExpenseData> expenses;
  final List<TransactionSplitData> transactionSplits;
  final List<AccountData> accounts;
  final List<TransferData> transfers;
  final List<CategoryData> categories;
  final List<TagData> tags;
  final List<TransactionTagData> transactionTags;
  final List<BudgetData> budgets;
  final List<CreditorData> creditors;
  final List<DebtorData> debtors;
  final List<SavingsAccountData> savingsAccounts;
  final List<InvestmentData> investments;
  final List<NetWorthHistoryData> netWorthHistory;
  final List<PlanningNoteData> planningNotes;
  final List<FinancialYearData> financialYears;
  final List<TransactionData> transactions;
  final List<TransactionRuleData> transactionRules;
  final List<ExchangeRateData> exchangeRates;
  final List<SheetKeyValue> syncMeta;

  const SheetsDataSnapshot({
    this.incomes = const <IncomeData>[],
    this.expenses = const <ExpenseData>[],
    this.transactionSplits = const <TransactionSplitData>[],
    this.accounts = const <AccountData>[],
    this.transfers = const <TransferData>[],
    this.categories = const <CategoryData>[],
    this.tags = const <TagData>[],
    this.transactionTags = const <TransactionTagData>[],
    this.budgets = const <BudgetData>[],
    this.creditors = const <CreditorData>[],
    this.debtors = const <DebtorData>[],
    this.savingsAccounts = const <SavingsAccountData>[],
    this.investments = const <InvestmentData>[],
    this.netWorthHistory = const <NetWorthHistoryData>[],
    this.planningNotes = const <PlanningNoteData>[],
    this.financialYears = const <FinancialYearData>[],
    this.transactions = const <TransactionData>[],
    this.transactionRules = const <TransactionRuleData>[],
    this.exchangeRates = const <ExchangeRateData>[],
    this.syncMeta = const <SheetKeyValue>[],
  });
}

/// Pure builder: turns a snapshot into `{tabName: [header, ...rows]}`.
///
/// * Every one of the [kSheetsTabNames] tabs is always present, even when
///   empty (header row only). This lets `syncScope` create all tabs once and
///   clear/rewrite them on every subsequent sync.
/// * No sample/demo rows are ever injected: only rows supplied in [data] are
///   emitted.
/// * Integer `entityId` tables are filtered with [SheetsScope.matchesIntEntityId];
///   legacy TEXT entity columns use [SheetsScope.matchesTextEntityId].
/// * Splits and transaction-tag links are limited to the transactions that
///   survived scope filtering, so no child row leaks across scopes.
class SheetsDataBuilder {
  SheetsDataBuilder._();

  static Map<String, List<List<Object?>>> build(
    SheetsScope scope,
    SheetsDataSnapshot data,
  ) {
    final incomes = data.incomes
        .where((r) => scope.matchesIntEntityId(r.entityId))
        .toList();
    final expenses = data.expenses
        .where((r) => scope.matchesIntEntityId(r.entityId))
        .toList();
    final incomeIds = incomes.map((r) => r.id).toSet();
    final expenseIds = expenses.map((r) => r.id).toSet();

    return <String, List<List<Object?>>>{
      'Incomes': _rows(
          [
            'Id',
            'Date',
            'Amount',
            'Base Amount',
            'Description',
            'Type',
            'Status',
            'Medium',
            'Income Stream',
            'Account Id',
            'Currency Code',
            'Tags',
            'Receipt Paths',
            'Notes',
            'Created At',
            'Updated At',
          ],
          incomes.map((r) => <Object?>[
                r.id,
                _date(r.dateEarned),
                r.amount,
                r.baseAmount,
                r.description,
                r.type,
                r.status,
                r.medium,
                r.incomeStreamName,
                r.accountId,
                r.currencyCode,
                r.tags.join(','),
                r.receiptPaths.join(','),
                r.notes,
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'Expenses': _rows(
          [
            'Id',
            'Date',
            'Amount',
            'Base Amount',
            'Description',
            'Category',
            'Subcategory',
            'Method',
            'Vendor',
            'Location',
            'Account Id',
            'Currency Code',
            'Tags',
            'Receipt Paths',
            'Notes',
            'Created At',
            'Updated At',
          ],
          expenses.map((r) => <Object?>[
                r.id,
                _date(r.dateSpent),
                r.amount,
                r.baseAmount,
                r.description,
                r.category,
                r.subcategory,
                r.method,
                r.vendor,
                r.location,
                r.accountId,
                r.currencyCode,
                r.tags.join(','),
                r.receiptPaths.join(','),
                r.notes,
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'TransactionSplits': _rows(
          [
            'Id',
            'Parent Kind',
            'Parent Id',
            'Amount',
            'Base Amount',
            'Category',
            'Subcategory',
            'Notes',
            'Created At',
          ],
          data.transactionSplits.where((r) {
            if (r.parentKind == 'expense')
              return expenseIds.contains(r.parentId);
            if (r.parentKind == 'income') return incomeIds.contains(r.parentId);
            return false;
          }).map((r) => <Object?>[
                r.id,
                r.parentKind,
                r.parentId,
                r.amount,
                r.baseAmount,
                r.category,
                r.subcategory,
                r.notes,
                _date(r.createdAt),
              ])),
      'Accounts': _rows(
          [
            'Id',
            'Name',
            'Type',
            'Account Number',
            'Institution',
            'Currency Code',
            'Opening Balance',
            'Active',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.accounts
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.name,
                    r.type,
                    r.accountNumber,
                    r.institution,
                    r.currencyCode,
                    r.openingBalance,
                    _bool(r.isActive),
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'Transfers': _rows(
          [
            'Id',
            'From Account Id',
            'To Account Id',
            'Amount',
            'Currency Code',
            'Date',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.transfers
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.fromAccountId,
                    r.toAccountId,
                    r.amount,
                    r.currencyCode,
                    _date(r.transferDate),
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'Categories': _rows(
          [
            'Id',
            'Kind',
            'Name',
            'Parent Id',
            'Active',
            'Created At',
            'Updated At',
          ],
          data.categories.map((r) => <Object?>[
                r.id,
                r.kind,
                r.name,
                r.parentId,
                _bool(r.isActive),
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'Tags': _rows(
          [
            'Id',
            'Name',
            'Color',
            'Created At',
          ],
          data.tags.map((r) => <Object?>[
                r.id,
                r.name,
                r.color,
                _date(r.createdAt),
              ])),
      'TransactionTags': _rows(
          [
            'Id',
            'Parent Kind',
            'Parent Id',
            'Tag Id',
            'Created At',
          ],
          data.transactionTags.where((r) {
            if (r.parentKind == 'expense')
              return expenseIds.contains(r.parentId);
            if (r.parentKind == 'income') return incomeIds.contains(r.parentId);
            return false;
          }).map((r) => <Object?>[
                r.id,
                r.parentKind,
                r.parentId,
                r.tagId,
                _date(r.createdAt),
              ])),
      'Budgets': _rows(
          [
            'Id',
            'Name',
            'Category',
            'Amount',
            'Spent',
            'Alert Threshold',
            'Start Date',
            'End Date',
            'Period',
            'Active',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.budgets.map((r) => <Object?>[
                r.id,
                r.name,
                r.category,
                r.amount,
                r.spent,
                r.alertThreshold,
                _date(r.startDate),
                _date(r.endDate),
                r.period,
                _bool(r.isActive),
                r.notes,
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'Creditors': _rows(
          [
            'Id',
            'Name',
            'Amount Owed',
            'Amount Paid',
            'Borrow Date',
            'Due Date',
            'Interest Rate',
            'Status',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.creditors
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.name,
                    r.amountOwed,
                    r.amountPaid,
                    _date(r.borrowDate),
                    _date(r.dueDate),
                    r.interestRate,
                    r.status,
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'Debtors': _rows(
          [
            'Id',
            'Name',
            'Amount Owed',
            'Amount Repaid',
            'Lent Date',
            'Repayment Date',
            'Interest Rate',
            'Status',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.debtors
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.name,
                    r.amountOwed,
                    r.amountRepaid,
                    _date(r.lentDate),
                    _date(r.repaymentDate),
                    r.interestRate,
                    r.status,
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'SavingsAccounts': _rows(
          [
            'Id',
            'Account Name',
            'Type',
            'Account Number',
            'Institution',
            'Current Balance',
            'Target Amount',
            'Interest Rate',
            'Opening Date',
            'Maturity Date',
            'Status',
            'Active',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.savingsAccounts
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.accountName,
                    r.type,
                    r.accountNumber,
                    r.institution,
                    r.currentBalance,
                    r.targetAmount,
                    r.interestRate,
                    _date(r.openingDate),
                    _date(r.maturityDate),
                    r.status,
                    _bool(r.isActive),
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'Investments': _rows(
          [
            'Id',
            'Name',
            'Type',
            'Start Date',
            'Maturity Date',
            'Initial Investment',
            'Current Value',
            'Expected Return',
            'Risk Level',
            'Status',
            'Institution',
            'Interest Rate',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.investments
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.name,
                    r.type,
                    _date(r.startDate),
                    _date(r.maturityDate),
                    r.initialInvestment,
                    r.currentValue,
                    r.expectedReturn,
                    r.riskLevel,
                    r.status,
                    r.institution,
                    r.interestRate,
                    r.notes,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'NetWorthHistory': _rows(
          [
            'Id',
            'Snapshot Date',
            'Total Assets',
            'Total Liabilities',
            'Net Worth',
            'Total Income',
            'Total Expenses',
            'Savings Rate',
            'Created At',
          ],
          data.netWorthHistory
              .where((r) => scope.matchesIntEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    _date(r.snapshotDate),
                    r.totalAssets,
                    r.totalLiabilities,
                    r.netWorth,
                    r.totalIncome,
                    r.totalExpenses,
                    r.savingsRate,
                    _date(r.createdAt),
                  ])),
      'PlanningNotes': _rows(
          [
            'Id',
            'Title',
            'Content',
            'Category',
            'Tags',
            'Completed',
            'Priority',
            'Entity Type',
            'Entity Id',
            'Created At',
            'Updated At',
          ],
          data.planningNotes
              .where((r) => scope.matchesTextEntityId(r.entityId))
              .map((r) => <Object?>[
                    r.id,
                    r.title,
                    r.content,
                    r.category,
                    r.tags.join(','),
                    _bool(r.isCompleted),
                    r.priority,
                    r.entityType,
                    r.entityId,
                    _date(r.createdAt),
                    _date(r.updatedAt),
                  ])),
      'FinancialYears': _rows(
          [
            'Id',
            'Name',
            'Start Date',
            'End Date',
            'Status',
            'Total Income',
            'Total Expense',
            'Net Profit',
            'Closed At',
            'Notes',
            'Created At',
            'Updated At',
          ],
          data.financialYears.map((r) => <Object?>[
                r.id,
                r.name,
                _date(r.startDate),
                _date(r.endDate),
                r.status,
                r.totalIncome,
                r.totalExpense,
                r.netProfit,
                _date(r.closedAt),
                r.notes,
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'Transactions': _rows(
          [
            'Id',
            'Date',
            'Amount',
            'Description',
            'Type',
            'Category',
            'Parent Entity Id',
            'Entity Type',
            'Reference',
            'Notes',
            'Created At',
          ],
          data.transactions
              .where((r) => scope.matchesTextEntityId(r.parentEntityId))
              .map((r) => <Object?>[
                    r.id,
                    _date(r.date),
                    r.amount,
                    r.description,
                    r.type,
                    r.category,
                    r.parentEntityId,
                    r.entityType,
                    r.reference,
                    r.notes,
                    _date(r.createdAt),
                  ])),
      'TransactionRules': _rows(
          [
            'Id',
            'Name',
            'Rule Type',
            'Conditions',
            'Actions',
            'Priority',
            'Active',
            'Match Count',
            'Last Matched At',
            'Created At',
            'Updated At',
          ],
          data.transactionRules.map((r) => <Object?>[
                r.id,
                r.name,
                r.ruleType,
                r.conditions,
                r.actions,
                r.priority,
                _bool(r.isActive),
                r.matchCount,
                _date(r.lastMatchedAt),
                _date(r.createdAt),
                _date(r.updatedAt),
              ])),
      'ExchangeRates': _rows(
          [
            'Currency Code',
            'Rate',
            'Updated At',
          ],
          data.exchangeRates.map((r) => <Object?>[
                r.currencyCode,
                r.rate,
                _date(r.updatedAt),
              ])),
      'SyncMeta': _rows([
        'Key',
        'Value',
      ], data.syncMeta.map((r) => <Object?>[r.key, r.value])),
    };
  }

  static List<List<Object?>> _rows(
    List<String> header,
    Iterable<List<Object?>> rows,
  ) {
    return <List<Object?>>[
      header,
      ...rows,
    ];
  }

  /// ISO-8601 keeps full timestamp fidelity and sorts lexicographically.
  static Object? _date(DateTime? date) => date?.toIso8601String() ?? '';

  static Object _bool(bool value) => value ? 'Yes' : 'No';
}
