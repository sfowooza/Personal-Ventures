import 'package:flutter/material.dart';

// Income Enums
enum IncomeType {
  salary,
  freelance,
  sideGig,
  investmentReturn,
  dividend,
  rental,
  gift,
  bonus,
  commission,
  refund,
  other
}

enum IncomeStatus {
  received,
  pending,
  cancelled,
  delayed
}

enum PaymentMedium {
  bankTransfer,
  mobileMoney,
  cash,
  cheque,
  paypal,
  cryptocurrency,
  other
}

// Expense Enums
enum ExpenseCategory {
  family,
  personal,
  business,
  education,
  healthcare,
  transport,
  utilities,
  food,
  entertainment,
  shopping,
  investment,
  charity,
  taxes,
  insurance,
  debt,
  other
}

enum PaymentMethod {
  cash,
  debitCard,
  creditCard,
  mobileMoney,
  bankTransfer,
  cheque,
  other
}

enum ExpensePriority {
  essential,    // Rent, food, utilities
  important,    // Insurance, savings
  discretionary // Entertainment, shopping
}

// Investment Enums
enum InvestmentType {
  realEstate,
  agriculture,  // Farming
  stocks,
  bonds,
  mutualFunds,
  cryptocurrency,
  business,
  commodities,
  fixedDeposit,
  nssf,        // National Social Security Fund
  reit,        // Real Estate Investment Trust
  rentalProperty,
  farming,
  livestock,
  other
}

enum InvestmentStatus {
  active,
  matured,
  sold,
  liquidated,
  underperforming,
  closed,
  pending
}

enum RiskLevel {
  low,
  medium,
  high,
  veryHigh
}

// Savings Enums
enum SavingsType {
  nssf,        // National Social Security Fund
  sacco,       // Savings and Credit Cooperative Organization
  pension,
  emergencyFund,
  goalBased,
  childEducation,
  retirement,
  general,
  fixedDeposit,
  chama,       // Rotating savings groups
  microfinance,
  moneyMarket,
  endowment,
  other
}

enum SavingsStatus {
  active,
  inactive,
  frozen,
  closed,
  matured
}

enum InterestFrequency {
  monthly,
  quarterly,
  annually
}

// Debt Enums
enum PaymentFrequency {
  weekly,
  biweekly,
  monthly,
  quarterly,
  annually,
  lumpSum
}

enum InterestType {
  simple,
  compound,
  none
}

enum DebtStatus {
  active,
  paid,
  overdue,
  defaulted,
  restructured
}

// Recurring Enums
enum RecurringFrequency {
  daily,
  weekly,
  biweekly,
  monthly,
  quarterly,
  annually
}

// Note Enums
enum NoteCategory {
  goal,
  idea,
  budgetPlan,
  reflection,
  reminder,
  analysis,
  other
}

enum EntityType {
  income,
  expense,
  investment,
  savings,
  creditor,
  debtor
}

// AI Insight Enums
enum InsightType {
  spendingPattern,
  savingOpportunity,
  riskAlert,
  goalProgress,
  unusualActivity,
  budgetAlert,
  debtReminder,
  investmentUpdate,
  cashFlowWarning,
  incomeFluctuation
}

enum Priority {
  critical,
  high,
  medium,
  low,
  info
}

// Transaction Enums
enum TransactionType {
  credit,
  debit
}

// Budget Enums
enum BudgetPeriod {
  weekly,
  monthly,
  quarterly,
  annually,
  custom
}

// Enums Extensions for Display Names
extension IncomeTypeExtension on IncomeType {
  String get displayName {
    switch (this) {
      case IncomeType.salary:
        return 'Salary';
      case IncomeType.freelance:
        return 'Freelance';
      case IncomeType.sideGig:
        return 'Side Gig';
      case IncomeType.investmentReturn:
        return 'Investment Return';
      case IncomeType.dividend:
        return 'Dividend';
      case IncomeType.rental:
        return 'Rental Income';
      case IncomeType.gift:
        return 'Gift';
      case IncomeType.bonus:
        return 'Bonus';
      case IncomeType.commission:
        return 'Commission';
      case IncomeType.refund:
        return 'Refund';
      case IncomeType.other:
        return 'Other';
    }
  }
}

extension ExpenseCategoryExtension on ExpenseCategory {
  String get displayName {
    switch (this) {
      case ExpenseCategory.family:
        return 'Family';
      case ExpenseCategory.personal:
        return 'Personal';
      case ExpenseCategory.business:
        return 'Business';
      case ExpenseCategory.education:
        return 'Education';
      case ExpenseCategory.healthcare:
        return 'Healthcare';
      case ExpenseCategory.transport:
        return 'Transport';
      case ExpenseCategory.utilities:
        return 'Utilities';
      case ExpenseCategory.food:
        return 'Food';
      case ExpenseCategory.entertainment:
        return 'Entertainment';
      case ExpenseCategory.shopping:
        return 'Shopping';
      case ExpenseCategory.investment:
        return 'Investment';
      case ExpenseCategory.charity:
        return 'Charity';
      case ExpenseCategory.taxes:
        return 'Taxes';
      case ExpenseCategory.insurance:
        return 'Insurance';
      case ExpenseCategory.debt:
        return 'Debt Payment';
      case ExpenseCategory.other:
        return 'Other';
    }
  }
}

extension InvestmentTypeExtension on InvestmentType {
  String get displayName {
    switch (this) {
      case InvestmentType.realEstate:
        return 'Real Estate';
      case InvestmentType.agriculture:
        return 'Agriculture';
      case InvestmentType.stocks:
        return 'Stocks';
      case InvestmentType.bonds:
        return 'Bonds';
      case InvestmentType.mutualFunds:
        return 'Mutual Funds';
      case InvestmentType.cryptocurrency:
        return 'Cryptocurrency';
      case InvestmentType.business:
        return 'Business';
      case InvestmentType.commodities:
        return 'Commodities';
      case InvestmentType.fixedDeposit:
        return 'Fixed Deposit';
      case InvestmentType.nssf:
        return 'NSSF';
      case InvestmentType.reit:
        return 'REIT';
      case InvestmentType.rentalProperty:
        return 'Rental Property';
      case InvestmentType.farming:
        return 'Farming';
      case InvestmentType.livestock:
        return 'Livestock';
      case InvestmentType.other:
        return 'Other';
    }
  }

  String get iconAsset {
    switch (this) {
      case InvestmentType.realEstate:
      case InvestmentType.rentalProperty:
        return 'assets/icons/real_estate.png';
      case InvestmentType.agriculture:
      case InvestmentType.farming:
        return 'assets/icons/farming.png';
      case InvestmentType.livestock:
        return 'assets/icons/livestock.png';
      case InvestmentType.stocks:
        return 'assets/icons/stocks.png';
      case InvestmentType.bonds:
        return 'assets/icons/bonds.png';
      case InvestmentType.mutualFunds:
        return 'assets/icons/mutual_funds.png';
      case InvestmentType.cryptocurrency:
        return 'assets/icons/crypto.png';
      case InvestmentType.business:
        return 'assets/icons/business.png';
      case InvestmentType.commodities:
        return 'assets/icons/commodities.png';
      case InvestmentType.fixedDeposit:
        return 'assets/icons/fixed_deposit.png';
      case InvestmentType.nssf:
        return 'assets/icons/nssf.png';
      case InvestmentType.reit:
        return 'assets/icons/reit.png';
      case InvestmentType.other:
        return 'assets/icons/investment_other.png';
    }
  }
}

extension SavingsTypeExtension on SavingsType {
  String get displayName {
    switch (this) {
      case SavingsType.nssf:
        return 'NSSF';
      case SavingsType.sacco:
        return 'SACCO';
      case SavingsType.pension:
        return 'Pension';
      case SavingsType.emergencyFund:
        return 'Emergency Fund';
      case SavingsType.goalBased:
        return 'Goal Based';
      case SavingsType.childEducation:
        return 'Child Education';
      case SavingsType.retirement:
        return 'Retirement';
      case SavingsType.general:
        return 'General Savings';
      case SavingsType.fixedDeposit:
        return 'Fixed Deposit';
      case SavingsType.chama:
        return 'Chama';
      case SavingsType.microfinance:
        return 'Microfinance';
      case SavingsType.moneyMarket:
        return 'Money Market';
      case SavingsType.endowment:
        return 'Endowment';
      case SavingsType.other:
        return 'Other';
    }
  }

  IconData get icon {
    switch (this) {
      case SavingsType.nssf:
        return Icons.account_balance;
      case SavingsType.sacco:
        return Icons.groups;
      case SavingsType.pension:
        return Icons.elderly;
      case SavingsType.emergencyFund:
        return Icons.medical_services;
      case SavingsType.goalBased:
        return Icons.flag;
      case SavingsType.childEducation:
        return Icons.school;
      case SavingsType.retirement:
        return Icons.beach_access;
      case SavingsType.general:
        return Icons.savings;
      case SavingsType.fixedDeposit:
        return Icons.lock_clock;
      case SavingsType.chama:
        return Icons.people;
      case SavingsType.microfinance:
        return Icons.account_balance_wallet;
      case SavingsType.moneyMarket:
        return Icons.trending_up;
      case SavingsType.endowment:
        return Icons.card_giftcard;
      case SavingsType.other:
        return Icons.help_outline;
    }
  }
}

extension SavingsStatusExtension on SavingsStatus {
  String get displayName {
    switch (this) {
      case SavingsStatus.active:
        return 'Active';
      case SavingsStatus.inactive:
        return 'Inactive';
      case SavingsStatus.frozen:
        return 'Frozen';
      case SavingsStatus.closed:
        return 'Closed';
      case SavingsStatus.matured:
        return 'Matured';
    }
  }
}

extension DebtStatusExtension on DebtStatus {
  String get displayName {
    switch (this) {
      case DebtStatus.active:
        return 'Active';
      case DebtStatus.paid:
        return 'Paid';
      case DebtStatus.overdue:
        return 'Overdue';
      case DebtStatus.defaulted:
        return 'Defaulted';
      case DebtStatus.restructured:
        return 'Restructured';
    }
  }
}

extension InsightTypeExtension on InsightType {
  String get displayName {
    switch (this) {
      case InsightType.spendingPattern:
        return 'Spending Pattern';
      case InsightType.savingOpportunity:
        return 'Saving Opportunity';
      case InsightType.riskAlert:
        return 'Risk Alert';
      case InsightType.goalProgress:
        return 'Goal Progress';
      case InsightType.unusualActivity:
        return 'Unusual Activity';
      case InsightType.budgetAlert:
        return 'Budget Alert';
      case InsightType.debtReminder:
        return 'Debt Reminder';
      case InsightType.investmentUpdate:
        return 'Investment Update';
      case InsightType.cashFlowWarning:
        return 'Cash Flow Warning';
      case InsightType.incomeFluctuation:
        return 'Income Fluctuation';
    }
  }
}
