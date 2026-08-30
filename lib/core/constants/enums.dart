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
  // Uganda / East Africa specific
  airtime,          // MTN / Airtel voice credit
  data,             // Mobile data bundles, home fiber
  tvSubscription,   // DSTV, Zuku, StarTimes, GoTV
  mobileMoneyFees,  // Send/withdraw fees and taxes
  schoolFees,       // Tuition, PTA, exam fees
  other
}

enum PaymentMethod {
  cash,
  debitCard,
  creditCard,
  mobileMoney,
  mtnMoMo,       // MTN Mobile Money (Uganda/Kenya/Tanzania/Rwanda)
  airtelMoney,   // Airtel Money (Uganda/Kenya/Tanzania/Rwanda)
  mpesa,         // M-Pesa (Kenya/Tanzania)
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
  // East Africa pension/retirement subtypes
  publicServicePension,  // Government pension scheme
  employerScheme,        // Employer-sponsored pension/provident fund
  umbrellaScheme,        // Multi-employer umbrella retirement scheme
  personalPension,       // Voluntary personal pension plan
  annuity,               // Life annuity / retirement income plan
  providentFund,         // Provident fund (lump-sum retirement)
  other
}

// NSSF Uganda benefit types
enum NssfBenefitType {
  ageBenefit,         // Age 55
  withdrawalBenefit,  // Age 50 + out of employment 1+ year
  midtermBenefit,     // Age 45+ + 10 years contributions
  survivorsBenefit,   // Paid to dependents of deceased member
  invalidityBenefit,  // Permanent loss of earning capacity
  emigrationBenefit,  // Member leaving Uganda permanently
  exemptedBenefit,    // Joining excepted employment category
  voluntary,          // Voluntary contributor (self-employed)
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
  debtor,
  business
}

// Business Enums
enum BusinessType {
  retail,
  service,
  manufacturing,
  agriculture,
  food,
  technology,
  consulting,
  transport,
  realEstate,
  construction,
  other
}

enum BusinessStatus {
  active,
  inactive,
  closed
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
      case ExpenseCategory.airtime:
        return 'Airtime';
      case ExpenseCategory.data:
        return 'Data & Internet';
      case ExpenseCategory.tvSubscription:
        return 'TV Subscription';
      case ExpenseCategory.mobileMoneyFees:
        return 'Mobile Money Fees';
      case ExpenseCategory.schoolFees:
        return 'School Fees';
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
      case SavingsType.publicServicePension:
        return 'Public Service Pension';
      case SavingsType.employerScheme:
        return 'Employer Pension Scheme';
      case SavingsType.umbrellaScheme:
        return 'Umbrella Retirement Scheme';
      case SavingsType.personalPension:
        return 'Personal Pension';
      case SavingsType.annuity:
        return 'Annuity';
      case SavingsType.providentFund:
        return 'Provident Fund';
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
      case SavingsType.publicServicePension:
        return Icons.account_balance;
      case SavingsType.employerScheme:
        return Icons.business_center;
      case SavingsType.umbrellaScheme:
        return Icons.umbrella;
      case SavingsType.personalPension:
        return Icons.person_outline;
      case SavingsType.annuity:
        return Icons.timeline;
      case SavingsType.providentFund:
        return Icons.savings;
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

extension NssfBenefitTypeExtension on NssfBenefitType {
  String get displayName {
    switch (this) {
      case NssfBenefitType.ageBenefit:
        return 'Age Benefit (55+)';
      case NssfBenefitType.withdrawalBenefit:
        return 'Withdrawal Benefit (50+, 1yr out)';
      case NssfBenefitType.midtermBenefit:
        return 'Midterm Benefit (45+, 10yr contributions)';
      case NssfBenefitType.survivorsBenefit:
        return 'Survivors Benefit';
      case NssfBenefitType.invalidityBenefit:
        return 'Invalidity Benefit';
      case NssfBenefitType.emigrationBenefit:
        return 'Emigration Benefit';
      case NssfBenefitType.exemptedBenefit:
        return 'Exempted Benefit';
      case NssfBenefitType.voluntary:
        return 'Voluntary Contributor';
    }
  }
}

extension PaymentMethodExtension on PaymentMethod {
  String get displayName {
    switch (this) {
      case PaymentMethod.cash:
        return 'Cash';
      case PaymentMethod.debitCard:
        return 'Debit Card';
      case PaymentMethod.creditCard:
        return 'Credit Card';
      case PaymentMethod.mobileMoney:
        return 'Mobile Money';
      case PaymentMethod.mtnMoMo:
        return 'MTN MoMo';
      case PaymentMethod.airtelMoney:
        return 'Airtel Money';
      case PaymentMethod.mpesa:
        return 'M-Pesa';
      case PaymentMethod.bankTransfer:
        return 'Bank Transfer';
      case PaymentMethod.cheque:
        return 'Cheque';
      case PaymentMethod.other:
        return 'Other';
    }
  }
}
