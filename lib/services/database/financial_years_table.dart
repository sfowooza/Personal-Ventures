import 'package:drift/drift.dart';

/// Financial Year Status Enum
enum FinancialYearStatus {
  active,   // Currently open for transactions
  closed,   // Closed but viewable
  archived, // Archived and encrypted
}

/// Financial Year Summary Model
/// Contains aggregated data for a financial year
class FinancialYearSummary {
  final int id;
  final String name;
  final DateTime startDate;
  final DateTime endDate;
  final FinancialYearStatus status;
  final double totalIncome;
  final double totalExpense;
  final double netProfit;
  final int transactionCount;
  final DateTime? closedAt;

  const FinancialYearSummary({
    required this.id,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.totalIncome,
    required this.totalExpense,
    required this.netProfit,
    required this.transactionCount,
    this.closedAt,
  });

  /// Calculate profit margin percentage
  double get profitMargin {
    if (totalIncome == 0) return 0;
    return (netProfit / totalIncome) * 100;
  }

  /// Format duration string
  String get duration {
    final months = (endDate.year - startDate.year) * 12 +
                   endDate.month - startDate.month + 1;
    return '$months month${months > 1 ? 's' : ''}';
  }
}

/// Archived Financial Data Model
/// Contains all data from a closed financial year
class ArchivedFinancialData {
  final String yearName;
  final DateTime startDate;
  final DateTime endDate;

  // All transactions for the year
  final List<Map<String, dynamic>> incomes;
  final List<Map<String, dynamic>> expenses;

  // Balances at year end
  final List<Map<String, dynamic>> investments;
  final List<Map<String, dynamic>> savings;

  // Debts at year end
  final List<Map<String, dynamic>> creditors;
  final List<Map<String, dynamic>> debtors;

  // Budgets for the year
  final List<Map<String, dynamic>> budgets;

  final DateTime archivedAt;

  const ArchivedFinancialData({
    required this.yearName,
    required this.startDate,
    required this.endDate,
    required this.incomes,
    required this.expenses,
    required this.investments,
    required this.savings,
    required this.creditors,
    required this.debtors,
    required this.budgets,
    required this.archivedAt,
  });

  /// Convert to JSON for encryption
  Map<String, dynamic> toJson() {
    return {
      'yearName': yearName,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'incomes': incomes,
      'expenses': expenses,
      'investments': investments,
      'savings': savings,
      'creditors': creditors,
      'debtors': debtors,
      'budgets': budgets,
      'archivedAt': archivedAt.toIso8601String(),
    };
  }

  /// Create from JSON
  factory ArchivedFinancialData.fromJson(Map<String, dynamic> json) {
    return ArchivedFinancialData(
      yearName: json['yearName'] as String,
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      incomes: (json['incomes'] as List).cast<Map<String, dynamic>>(),
      expenses: (json['expenses'] as List).cast<Map<String, dynamic>>(),
      investments: (json['investments'] as List).cast<Map<String, dynamic>>(),
      savings: (json['savings'] as List).cast<Map<String, dynamic>>(),
      creditors: (json['creditors'] as List).cast<Map<String, dynamic>>(),
      debtors: (json['debtors'] as List).cast<Map<String, dynamic>>(),
      budgets: (json['budgets'] as List).cast<Map<String, dynamic>>(),
      archivedAt: DateTime.parse(json['archivedAt'] as String),
    );
  }
}
