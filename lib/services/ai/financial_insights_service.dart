import 'dart:async';
import 'package:drift/drift.dart';
import '../database/drift_service.dart';
import '../../core/utils/currency_formatter.dart';

/// AI-Powered Financial Insights Service
/// Analyzes user's financial data and provides actionable recommendations
class FinancialInsightsService {
  /// Generate all insights based on current financial data
  static Future<List<FinancialInsight>> generateInsights() async {
    final db = DriftService.instance;
    final insights = <FinancialInsight>[];

    // Get current financial data
    final incomes = await db.select(db.incomes).get();
    final expenses = await db.select(db.expenses).get();
    final savings = await db.select(db.savingsAccounts).get();
    final investments = await db.select(db.investments).get();
    final creditors = await db.select(db.creditors).get();
    final debtors = await db.select(db.debtors).get();
    final budgets = await db.select(db.budgets).get();

    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month, 1);
    final lastMonth = now.month == 1
        ? DateTime(now.year - 1, 12, 1)
        : DateTime(now.year, now.month - 1, 1);

    // 1. Cash Flow Analysis
    await _analyzeCashFlow(insights, incomes, expenses, currentMonth);

    // 2. Spending Pattern Analysis
    await _analyzeSpendingPatterns(insights, expenses, currentMonth);

    // 3. Savings Health Check
    _analyzeSavings(insights, savings);

    // 4. Investment Performance
    _analyzeInvestments(insights, investments);

    // 5. Debt Management
    _analyzeDebts(insights, creditors, debtors);

    // 6. Budget Utilization
    _analyzeBudgets(insights, budgets, expenses);

    // 7. Income Diversification
    _analyzeIncomeDiversification(insights, incomes);

    // 8. Financial Health Score
    _calculateFinancialHealthScore(
        insights, incomes, expenses, savings, investments, creditors, debtors);

    // 9. Monthly Trend Analysis
    await _analyzeMonthlyTrends(
        insights, incomes, expenses, currentMonth, lastMonth);

    // 10. Recommendations
    _generateRecommendations(insights);

    return insights;
  }

  /// Analyze cash flow - income vs expenses
  static Future<void> _analyzeCashFlow(
    List<FinancialInsight> insights,
    List<IncomeData> incomes,
    List<ExpenseData> expenses,
    DateTime currentMonth,
  ) async {
    // Get current month's income and expenses
    final currentMonthIncomes = incomes
        .where((i) =>
            i.dateEarned.year == currentMonth.year &&
            i.dateEarned.month == currentMonth.month)
        .toList();

    final currentMonthExpenses = expenses
        .where((e) =>
            e.dateSpent.year == currentMonth.year &&
            e.dateSpent.month == currentMonth.month)
        .toList();

    final totalIncome = currentMonthIncomes.fold<double>(
        0, (sum, i) => sum + (i.baseAmount ?? i.amount));
    final totalExpense = currentMonthExpenses.fold<double>(
        0, (sum, e) => sum + (e.baseAmount ?? e.amount));
    final netCashFlow = totalIncome - totalExpense;

    final savingsRate =
        totalIncome > 0 ? (netCashFlow / totalIncome * 100).toDouble() : 0.0;

    if (netCashFlow < 0) {
      insights.add(FinancialInsight(
        type: InsightType.cashFlow,
        priority: InsightPriority.critical,
        title: 'Negative Cash Flow Alert',
        description:
            'You\'re spending ${CurrencyFormatter.format(netCashFlow.abs())} more than you earn this month.',
        recommendation:
            'Review your expenses and cut back on non-essential spending immediately.',
        impactAmount: netCashFlow,
        actionableSteps: [
          'Identify and reduce top 3 expense categories',
          'Pause non-essential subscriptions',
          'Consider deferring large purchases until cash flow improves',
        ],
        category: 'cash_flow',
      ));
    } else if (savingsRate < 10) {
      insights.add(FinancialInsight(
        type: InsightType.cashFlow,
        priority: InsightPriority.warning,
        title: 'Low Savings Rate',
        description:
            'Your savings rate is ${savingsRate.toStringAsFixed(1)}%, below the recommended 20%.',
        recommendation:
            'Aim to save at least 20% of your income for financial stability.',
        impactAmount: totalIncome * 0.2 - netCashFlow,
        actionableSteps: [
          'Set up automatic transfer to savings on payday',
          'Track spending to identify areas to cut back',
          'Review and renegotiate recurring expenses',
        ],
        category: 'savings',
      ));
    } else if (savingsRate >= 30) {
      insights.add(FinancialInsight(
        type: InsightType.cashFlow,
        priority: InsightPriority.positive,
        title: 'Excellent Savings Rate!',
        description:
            'You\'re saving ${savingsRate.toStringAsFixed(1)}}% of your income - well above the recommended 20%.',
        recommendation:
            'Consider investing extra savings for long-term growth.',
        impactAmount: netCashFlow,
        actionableSteps: [
          'Explore investment opportunities for surplus funds',
          'Review emergency fund adequacy',
          'Consider increasing retirement contributions',
        ],
        category: 'savings',
      ));
    }
  }

  /// Analyze spending patterns by category
  static Future<void> _analyzeSpendingPatterns(
    List<FinancialInsight> insights,
    List<ExpenseData> expenses,
    DateTime currentMonth,
  ) async {
    // Group expenses by category
    final categorySpending = <String, double>{};

    for (final expense in expenses) {
      if (expense.dateSpent.year == currentMonth.year &&
          expense.dateSpent.month == currentMonth.month) {
        categorySpending[expense.category] =
            (categorySpending[expense.category] ?? 0) +
                (expense.baseAmount ?? expense.amount);
      }
    }

    // Find highest spending category
    if (categorySpending.isNotEmpty) {
      final topCategory =
          categorySpending.entries.reduce((a, b) => a.value > b.value ? a : b);

      final totalSpent =
          categorySpending.values.fold<double>(0, (a, b) => a + b);
      final percentage = (topCategory.value / totalSpent * 100);

      if (percentage > 40) {
        insights.add(FinancialInsight(
          type: InsightType.spending,
          priority: InsightPriority.warning,
          title: 'High Spending in ${_formatCategory(topCategory.key)}',
          description:
              '${_formatCategory(topCategory.key)} accounts for ${percentage.toStringAsFixed(0)}% of your expenses.',
          recommendation:
              'Diversify your spending to avoid over-reliance on one category.',
          impactAmount: topCategory.value,
          actionableSteps: [
            'Set a budget cap for ${_formatCategory(topCategory.key)}',
            'Look for cheaper alternatives in this category',
            'Track if this spending is necessary or discretionary',
          ],
          category: topCategory.key.toLowerCase(),
        ));
      }
    }

    // Check for recurring expenses
    final recurringExpenses = expenses.where((e) => e.isRecurring).toList();
    if (recurringExpenses.length > 5) {
      final recurringTotal = recurringExpenses.fold<double>(
          0, (sum, e) => sum + (e.baseAmount ?? e.amount));
      insights.add(FinancialInsight(
        type: InsightType.spending,
        priority: InsightPriority.info,
        title: 'Multiple Recurring Expenses',
        description:
            'You have ${recurringExpenses.length} recurring expenses totaling ${CurrencyFormatter.format(recurringTotal)} per month.',
        recommendation:
            'Review recurring expenses and cancel unused subscriptions.',
        impactAmount: recurringTotal,
        actionableSteps: [
          'Audit all subscriptions and memberships',
          'Negotiate better rates on essential services',
          'Set reminders to review recurring expenses quarterly',
        ],
        category: 'recurring',
      ));
    }
  }

  /// Analyze savings accounts
  static void _analyzeSavings(
    List<FinancialInsight> insights,
    List<SavingsAccountData> savings,
  ) {
    if (savings.isEmpty) {
      insights.add(FinancialInsight(
        type: InsightType.savings,
        priority: InsightPriority.critical,
        title: 'No Savings Accounts',
        description: 'You don\'t have any savings accounts set up yet.',
        recommendation:
            'Start an emergency fund with at least 3-6 months of expenses.',
        impactAmount: null,
        actionableSteps: [
          'Open a high-yield savings account',
          'Set up automatic monthly transfers',
          'Start with a small goal like UGX 500,000',
        ],
        category: 'savings',
      ));
      return;
    }

    final totalBalance =
        savings.fold<double>(0, (sum, s) => sum + s.currentBalance);
    final totalTarget =
        savings.fold<double>(0, (sum, s) => sum + s.targetAmount);

    // Check if savings goals are being met
    final activeSavings = savings.where((s) => s.isActive == true).toList();
    for (final saving in activeSavings) {
      final progress = saving.targetAmount > 0
          ? (saving.currentBalance / saving.targetAmount * 100)
          : 100.0;

      if (progress < 25 && saving.targetAmount > 0) {
        insights.add(FinancialInsight(
          type: InsightType.savings,
          priority: InsightPriority.warning,
          title: 'Behind on Savings Goal: ${saving.accountName}',
          description:
              'You\'ve only saved ${progress.toStringAsFixed(0)}% of your ${CurrencyFormatter.format(saving.targetAmount)} goal.',
          recommendation:
              'Increase your monthly contribution to reach your target.',
          impactAmount: saving.targetAmount - saving.currentBalance,
          actionableSteps: [
            'Calculate required monthly contribution',
            'Set up automatic transfers',
            'Review and adjust target if unrealistic',
          ],
          category: 'savings',
          entityId: saving.id.toString(),
        ));
      } else if (progress >= 100) {
        insights.add(FinancialInsight(
          type: InsightType.savings,
          priority: InsightPriority.positive,
          title: 'Savings Goal Achieved: ${saving.accountName}',
          description:
              'Congratulations! You\'ve reached your ${CurrencyFormatter.format(saving.targetAmount)} goal.',
          recommendation:
              'Consider setting a new goal or investing the surplus.',
          impactAmount: saving.currentBalance,
          actionableSteps: [
            'Set a new savings goal',
            'Explore investment opportunities',
            'Reallocate funds to other financial priorities',
          ],
          category: 'savings',
          entityId: saving.id.toString(),
        ));
      }
    }

    // Check for idle funds
    if (totalBalance > 1000000) {
      // More than 1M UGX in regular savings
      insights.add(FinancialInsight(
        type: InsightType.investment,
        priority: InsightPriority.suggestion,
        title: 'Consider Investing Idle Funds',
        description:
            'You have ${CurrencyFormatter.format(totalBalance)} in savings. Consider investing for better returns.',
        recommendation:
            'Move excess funds to high-yield accounts or investments.',
        impactAmount: totalBalance * 0.08, // Potential 8% annual return
        actionableSteps: [
          'Research low-risk investment options',
          'Consider fixed deposits or Treasury bills',
          'Maintain 3-6 months expenses as emergency fund',
          'Invest excess for long-term growth',
        ],
        category: 'investment',
      ));
    }
  }

  /// Analyze investment performance
  static void _analyzeInvestments(
    List<FinancialInsight> insights,
    List<InvestmentData> investments,
  ) {
    if (investments.isEmpty) {
      insights.add(FinancialInsight(
        type: InsightType.investment,
        priority: InsightPriority.suggestion,
        title: 'Start Your Investment Journey',
        description:
            'You don\'t have any investments yet. Consider starting small.',
        recommendation:
            'Even small investments can grow significantly over time.',
        impactAmount: null,
        actionableSteps: [
          'Research low-risk investment options',
          'Consider unit trusts or money market funds',
          'Start with an amount you\'re comfortable with',
          'Focus on consistent investing over timing the market',
        ],
        category: 'investment',
      ));
      return;
    }

    // Check investment performance
    for (final investment in investments) {
      final currentValue = investment.currentValue;
      final initialInvestment = investment.initialInvestment;
      final returns = currentValue - initialInvestment;
      final returnPercent =
          initialInvestment > 0 ? (returns / initialInvestment * 100) : 0.0;

      // Check if investment is at a loss
      if (returns < 0) {
        insights.add(FinancialInsight(
          type: InsightType.investment,
          priority: InsightPriority.warning,
          title: 'Underperforming Investment: ${investment.name}',
          description:
              'This investment is down ${returnPercent.abs().toStringAsFixed(1)}% (UGX ${CurrencyFormatter.format(returns.abs())}).',
          recommendation:
              'Review if this investment aligns with your long-term goals.',
          impactAmount: returns,
          actionableSteps: [
            'Review investment thesis and rationale',
            'Consider if this is temporary or structural',
            'Don\'t panic sell without proper analysis',
            'Consider averaging down if fundamentals remain strong',
          ],
          category: 'investment',
          entityId: investment.id.toString(),
        ));
      } else if (returnPercent > 20) {
        insights.add(FinancialInsight(
          type: InsightType.investment,
          priority: InsightPriority.positive,
          title: 'Strong Performance: ${investment.name}',
          description:
              'This investment has gained ${returnPercent.toStringAsFixed(1)}%!',
          recommendation:
              'Consider taking some profits or rebalancing your portfolio.',
          impactAmount: returns,
          actionableSteps: [
            'Review if profits should be locked in',
            'Rebalance to maintain target asset allocation',
            'Consider tax implications of selling',
            'Reinvest proceeds if still aligned with goals',
          ],
          category: 'investment',
          entityId: investment.id.toString(),
        ));
      }
    }

    // Check portfolio diversification
    final totalInvested =
        investments.fold<double>(0, (sum, i) => sum + i.initialInvestment);
    final types = <String, double>{};
    for (final inv in investments) {
      types[inv.type] = (types[inv.type] ?? 0) + inv.initialInvestment;
    }

    if (types.length <= 2 && investments.length > 1) {
      insights.add(FinancialInsight(
        type: InsightType.investment,
        priority: InsightPriority.suggestion,
        title: 'Diversify Your Portfolio',
        description:
            'You have investments in only ${types.length} types. Diversification reduces risk.',
        recommendation:
            'Consider adding different asset classes to your portfolio.',
        impactAmount: null,
        actionableSteps: [
          'Add fixed income securities for stability',
          'Consider index funds for broad market exposure',
          'Include international investments',
          'Maintain appropriate risk level for your goals',
        ],
        category: 'investment',
      ));
    }
  }

  /// Analyze debt situation
  static void _analyzeDebts(
    List<FinancialInsight> insights,
    List<CreditorData> creditors,
    List<DebtorData> debtors,
  ) {
    // Money owed to others (creditors)
    if (creditors.isNotEmpty) {
      final totalOwed = creditors.fold<double>(
          0, (sum, c) => sum + (c.amountOwed - c.amountPaid));
      final totalPaid =
          creditors.fold<double>(0, (sum, c) => sum + c.amountPaid);
      final totalDebt = totalOwed + totalPaid;

      // Check for overdue debts
      final overdue = creditors
          .where((c) =>
              c.dueDate != null &&
              c.dueDate!.isBefore(DateTime.now()) &&
              (c.amountOwed - c.amountPaid) > 0)
          .toList();

      if (overdue.isNotEmpty) {
        insights.add(FinancialInsight(
          type: InsightType.debt,
          priority: InsightPriority.critical,
          title: 'Overdue Debt Alert',
          description:
              'You have ${overdue.length} overdue debts totaling ${CurrencyFormatter.format(totalOwed)}.',
          recommendation:
              'Prioritize settling overdue debts to avoid penalties and credit issues.',
          impactAmount: totalOwed,
          actionableSteps: [
            'Contact creditors to arrange payment plans',
            'Prioritize high-interest debts first',
            'Consider consolidating debts',
            'Allocate emergency funds to clear overdue amounts',
          ],
          category: 'debt',
        ));
      }

      // Check debt-to-income ratio (simplified)
      if (totalDebt > 0) {
        final progress = totalPaid / totalDebt;
        if (progress < 0.3) {
          insights.add(FinancialInsight(
            type: InsightType.debt,
            priority: InsightPriority.warning,
            title: 'Debt Repayment Progress',
            description:
                'You\'ve paid off ${progress.toStringAsFixed(0)}% of your total debt.',
            recommendation:
                'Increase debt repayments to become debt-free faster.',
            impactAmount: totalOwed,
            actionableSteps: [
              'Use debt avalanche method (highest interest first)',
              'Or use debt snowball (smallest balance first)',
              'Consider debt consolidation for lower rates',
              'Avoid taking on new debt until existing is cleared',
            ],
            category: 'debt',
          ));
        }
      }
    }

    // Money owed to user (debtors)
    if (debtors.isNotEmpty) {
      final totalOwedToYou = debtors.fold<double>(
          0, (sum, d) => sum + (d.amountOwed - d.amountRepaid));

      // Check for overdue receivables
      final overdueReceivables = debtors
          .where((d) =>
              d.repaymentDate != null &&
              d.repaymentDate!.isBefore(DateTime.now()) &&
              (d.amountOwed - d.amountRepaid) > 0)
          .toList();

      if (overdueReceivables.isNotEmpty) {
        final overdueAmount = overdueReceivables.fold<double>(
            0, (sum, d) => sum + (d.amountOwed - d.amountRepaid));

        insights.add(FinancialInsight(
          type: InsightType.debt,
          priority: InsightPriority.warning,
          title: 'Overdue Payments to Collect',
          description:
              '${overdueReceivables.length} people owe you ${CurrencyFormatter.format(overdueAmount)} that is overdue.',
          recommendation:
              'Follow up on overdue payments to improve your cash flow.',
          impactAmount: overdueAmount,
          actionableSteps: [
            'Send polite reminders to all debtors',
            'Consider setting up payment plans',
            'Document all communications for legal purposes',
            'Evaluate if the relationship is worth maintaining',
          ],
          category: 'debtors',
        ));
      }
    }
  }

  /// Analyze budget utilization
  static void _analyzeBudgets(
    List<FinancialInsight> insights,
    List<BudgetData> budgets,
    List<ExpenseData> expenses,
  ) {
    for (final budget in budgets) {
      if (!budget.isActive) continue;

      final spent = budget.spent;
      final budgetAmount = budget.amount;
      final utilization = budgetAmount > 0 ? (spent / budgetAmount * 100) : 0;
      // Per-budget threshold from the create/edit slider (80% default).
      final warningAt =
          budget.alertThreshold > 0 ? budget.alertThreshold : 80.0;

      if (utilization >= 100) {
        insights.add(FinancialInsight(
          type: InsightType.budget,
          priority: InsightPriority.critical,
          title: 'Budget Exceeded: ${budget.name}',
          description:
              'You\'ve used ${utilization.toStringAsFixed(0)}% of your ${budget.name} budget — over the ${budgetAmount.toStringAsFixed(0)} limit.',
          recommendation:
              'Stop spending in this category immediately or reallocate from other categories.',
          impactAmount: spent - budgetAmount,
          actionableSteps: [
            'Avoid any more non-essential purchases in this category',
            'Review if reallocation from other budgets is possible',
            'Consider this when planning next month\'s budget',
            'Track remaining budget daily for the rest of the month',
          ],
          category: budget.category.toLowerCase(),
          entityId: budget.id.toString(),
        ));
      } else if (utilization >= warningAt) {
        insights.add(FinancialInsight(
          type: InsightType.budget,
          priority: InsightPriority.warning,
          title: 'Budget Alert: ${budget.name}',
          description:
              'You\'ve used ${utilization.toStringAsFixed(0)}% of your ${budget.name} budget.',
          recommendation:
              'Be cautious with remaining spending in this category.',
          impactAmount: budgetAmount - spent,
          actionableSteps: [
            'Track every expense in this category',
            'Prioritize essential over discretionary spending',
            'Consider cheaper alternatives for planned purchases',
          ],
          category: budget.category.toLowerCase(),
          entityId: budget.id.toString(),
        ));
      } else if (utilization < 50 &&
          budget.endDate
              .isBefore(DateTime.now().add(const Duration(days: 7)))) {
        insights.add(FinancialInsight(
          type: InsightType.budget,
          priority: InsightPriority.positive,
          title: 'Under Budget: ${budget.name}',
          description:
              'Great job! You\'ve only used ${utilization.toStringAsFixed(0)}% of your ${budget.name} budget.',
          recommendation:
              'Consider saving the surplus or transferring it to another category.',
          impactAmount: budgetAmount - spent,
          actionableSteps: [
            'Allocate surplus to savings or investments',
            'Carry forward to next month if possible',
            'Treat yourself within reason for staying on budget',
          ],
          category: budget.category.toLowerCase(),
          entityId: budget.id.toString(),
        ));
      }
    }
  }

  /// Analyze income diversification
  static void _analyzeIncomeDiversification(
    List<FinancialInsight> insights,
    List<IncomeData> incomes,
  ) {
    if (incomes.isEmpty) {
      insights.add(FinancialInsight(
        type: InsightType.income,
        priority: InsightPriority.critical,
        title: 'No Income Recorded',
        description: 'You haven\'t recorded any income sources yet.',
        recommendation:
            'Track all your income to understand your financial picture.',
        impactAmount: null,
        actionableSteps: [
          'Add your salary or business income',
          'Include side hustles and part-time work',
          'Track investment income and dividends',
          'Record any other income sources',
        ],
        category: 'income',
      ));
      return;
    }

    // Group by income type
    final typeGroups = <String, List<IncomeData>>{};
    for (final income in incomes) {
      typeGroups.putIfAbsent(income.type, () => []).add(income);
    }

    if (typeGroups.length == 1) {
      insights.add(FinancialInsight(
        type: InsightType.income,
        priority: InsightPriority.suggestion,
        title: 'Diversify Your Income',
        description:
            'All your income comes from one source. Consider diversifying for stability.',
        recommendation: 'Multiple income streams provide financial security.',
        impactAmount: null,
        actionableSteps: [
          'Explore side business opportunities',
          'Consider freelance work in your field',
          'Look into passive income sources',
          'Monetize your skills or hobbies',
        ],
        category: 'income',
      ));
    }
  }

  /// Calculate overall financial health score
  static void _calculateFinancialHealthScore(
    List<FinancialInsight> insights,
    List<IncomeData> incomes,
    List<ExpenseData> expenses,
    List<SavingsAccountData> savings,
    List<InvestmentData> investments,
    List<CreditorData> creditors,
    List<DebtorData> debtors,
  ) {
    // Only calculate health score if there's actual financial data
    final hasAnyData = incomes.isNotEmpty ||
        expenses.isNotEmpty ||
        savings.isNotEmpty ||
        investments.isNotEmpty ||
        creditors.isNotEmpty ||
        debtors.isNotEmpty;

    if (!hasAnyData) {
      // Don't add health score insight when no data exists
      return;
    }

    int score = 100;

    // Calculate total income and expenses
    final totalIncome =
        incomes.fold<double>(0, (sum, i) => sum + (i.baseAmount ?? i.amount));
    final totalExpense =
        expenses.fold<double>(0, (sum, e) => sum + (e.baseAmount ?? e.amount));
    final savingsRate = totalIncome > 0
        ? ((totalIncome - totalExpense) / totalIncome * 100).toDouble()
        : 0.0;

    // Savings score (0-30 points)
    if (savingsRate < 0)
      score -= 30;
    else if (savingsRate < 10)
      score -= 20;
    else if (savingsRate < 20)
      score -= 10;
    else if (savingsRate >= 30) score += 5; // Bonus

    // Emergency fund (0-20 points)
    final totalSavings =
        savings.fold<double>(0, (sum, s) => sum + s.currentBalance);
    final monthlyExpenses = expenses.length > 0
        ? (totalExpense /
                (expenses.map((e) => e.dateSpent.month).toSet().length))
            .toDouble()
        : totalExpense;
    final emergencyMonths =
        monthlyExpenses > 0 ? (totalSavings / monthlyExpenses).toDouble() : 0.0;

    if (emergencyMonths < 1)
      score -= 20;
    else if (emergencyMonths < 3)
      score -= 10;
    else if (emergencyMonths >= 6) score += 5;

    // Debt burden (0-20 points)
    final totalDebt = creditors.fold<double>(
        0, (sum, c) => sum + (c.amountOwed - c.amountPaid));
    final debtToIncome =
        totalIncome > 0 ? (totalDebt / totalIncome * 100).toDouble() : 0.0;

    if (debtToIncome > 50)
      score -= 20;
    else if (debtToIncome > 30)
      score -= 10;
    else if (debtToIncome < 10 && totalDebt > 0) score += 5;

    // Investments (0-15 points)
    if (investments.isEmpty)
      score -= 15;
    else if (investments.length >= 3) score += 5;

    // Diversification (0-15 points)
    final incomeTypes = incomes.map((i) => i.type).toSet().length;
    if (incomeTypes >= 3)
      score += 5;
    else if (incomeTypes == 1) score -= 10;

    // Cap score
    score = score.clamp(0, 100);

    // Calculate breakdown values for display
    final incomeStabilityVal = (incomeTypes / 3).clamp(0.0, 1.0).toDouble();
    final savingsRateVal = (savingsRate / 100).clamp(0.0, 1.0);
    final debtManagementVal =
        totalDebt == 0 ? 1.0 : (1 - debtToIncome / 100).clamp(0.0, 1.0);
    final budgetDisciplineVal =
        0.5; // Will be calculated from actual budget data

    String healthLevel;
    Color healthColor;

    if (score >= 80) {
      healthLevel = 'Excellent';
      healthColor = const Color(0xFF4CAF50);
    } else if (score >= 60) {
      healthLevel = 'Good';
      healthColor = const Color(0xFF8BC34A);
    } else if (score >= 40) {
      healthLevel = 'Fair';
      healthColor = const Color(0xFFFF9800);
    } else {
      healthLevel = 'Needs Improvement';
      healthColor = const Color(0xFFF44336);
    }

    insights.add(FinancialInsight(
      type: InsightType.health,
      priority:
          score >= 60 ? InsightPriority.positive : InsightPriority.warning,
      title: 'Financial Health Score: $score/100 - $healthLevel',
      description: _getHealthDescription(
          score, savingsRate, emergencyMonths, debtToIncome),
      recommendation: _getHealthRecommendation(score),
      impactAmount: null,
      actionableSteps: _getHealthActionItems(
          score, savingsRate, emergencyMonths, debtToIncome),
      category: 'health',
      healthScore: score,
      incomeStability: incomeStabilityVal,
      savingsRateBreakdown: savingsRateVal,
      debtManagement: debtManagementVal,
      budgetDiscipline: budgetDisciplineVal,
    ));
  }

  static String _getHealthDescription(int score, double savingsRate,
      double emergencyMonths, double debtToIncome) {
    final points = <String>[];

    if (savingsRate >= 20) {
      points.add('Strong savings rate (${savingsRate.toStringAsFixed(0)}%)');
    } else if (savingsRate < 0) {
      points.add('Negative cash flow');
    } else {
      points.add(
          'Savings rate could improve (${savingsRate.toStringAsFixed(0)}%)');
    }

    if (emergencyMonths >= 6) {
      points.add(
          'Solid emergency fund (${emergencyMonths.toStringAsFixed(1)} months)');
    } else if (emergencyMonths < 1) {
      points.add('No emergency fund');
    }

    if (debtToIncome < 10) {
      points.add('Low debt burden');
    } else if (debtToIncome > 30) {
      points.add(
          'High debt-to-income ratio (${debtToIncome.toStringAsFixed(0)}%)');
    }

    return points.join(' • ');
  }

  static String _getHealthRecommendation(int score) {
    if (score >= 80) {
      return 'Your financial health is excellent! Focus on growing wealth and optimizing your strategy.';
    } else if (score >= 60) {
      return 'You\'re doing well, but there\'s room for improvement. Focus on the areas flagged above.';
    } else if (score >= 40) {
      return 'Your finances need attention. Address the critical issues first to improve your score.';
    } else {
      return 'Your financial health needs significant improvement. Start with emergency savings and debt reduction.';
    }
  }

  static List<String> _getHealthActionItems(int score, double savingsRate,
      double emergencyMonths, double debtToIncome) {
    final items = <String>[];

    if (savingsRate < 20) {
      items.add('Increase savings rate to at least 20%');
    }
    if (emergencyMonths < 3) {
      items.add('Build emergency fund to 3-6 months of expenses');
    }
    if (debtToIncome > 30) {
      items.add('Focus on reducing high-interest debt');
    }
    if (score >= 80) {
      items.add('Consider increasing investments for wealth growth');
    }

    return items;
  }

  /// Analyze month-over-month trends
  static Future<void> _analyzeMonthlyTrends(
    List<FinancialInsight> insights,
    List<IncomeData> incomes,
    List<ExpenseData> expenses,
    DateTime currentMonth,
    DateTime lastMonth,
  ) async {
    // Calculate current month totals
    final currentIncome = incomes
        .where((i) =>
            i.dateEarned.year == currentMonth.year &&
            i.dateEarned.month == currentMonth.month)
        .fold<double>(0, (sum, i) => sum + (i.baseAmount ?? i.amount));
    final currentExpense = expenses
        .where((e) =>
            e.dateSpent.year == currentMonth.year &&
            e.dateSpent.month == currentMonth.month)
        .fold<double>(0, (sum, e) => sum + (e.baseAmount ?? e.amount));

    // Calculate last month totals
    final lastIncome = incomes
        .where((i) =>
            i.dateEarned.year == lastMonth.year &&
            i.dateEarned.month == lastMonth.month)
        .fold<double>(0, (sum, i) => sum + (i.baseAmount ?? i.amount));
    final lastExpense = expenses
        .where((e) =>
            e.dateSpent.year == lastMonth.year &&
            e.dateSpent.month == lastMonth.month)
        .fold<double>(0, (sum, e) => sum + (e.baseAmount ?? e.amount));

    // Calculate trends
    final incomeChange =
        lastIncome > 0 ? ((currentIncome - lastIncome) / lastIncome * 100) : 0;
    final expenseChange = lastExpense > 0
        ? ((currentExpense - lastExpense) / lastExpense * 100)
        : 0;

    if (incomeChange > 10) {
      insights.add(FinancialInsight(
        type: InsightType.trend,
        priority: InsightPriority.positive,
        title: 'Income Increased ${incomeChange.toStringAsFixed(0)}%',
        description:
            'Your income this month (${CurrencyFormatter.format(currentIncome)}) is higher than last month.',
        recommendation:
            'Keep up the good work! Consider saving or investing the extra income.',
        impactAmount: currentIncome - lastIncome,
        actionableSteps: [
          'Allocate extra income to financial goals',
          'Review what drove the increase',
          'Avoid lifestyle inflation',
        ],
        category: 'trend',
      ));
    } else if (incomeChange < -10) {
      insights.add(FinancialInsight(
        type: InsightType.trend,
        priority: InsightPriority.warning,
        title: 'Income Decreased ${incomeChange.abs().toStringAsFixed(0)}%',
        description:
            'Your income this month (${CurrencyFormatter.format(currentIncome)}) is lower than last month.',
        recommendation: 'Review the cause and plan for more stable income.',
        impactAmount: currentIncome - lastIncome,
        actionableSteps: [
          'Identify why income decreased',
          'Diversify income sources if possible',
          'Adjust spending to match current income',
        ],
        category: 'trend',
      ));
    }

    if (expenseChange > 15) {
      insights.add(FinancialInsight(
        type: InsightType.trend,
        priority: InsightPriority.warning,
        title: 'Spending Increased ${expenseChange.toStringAsFixed(0)}%',
        description:
            'Your expenses this month (${CurrencyFormatter.format(currentExpense)}) are significantly higher.',
        recommendation:
            'Review what caused the increase and control discretionary spending.',
        impactAmount: currentExpense - lastExpense,
        actionableSteps: [
          'Review new expenses this month',
          'Identify one-time vs recurring increases',
          'Adjust budget if necessary',
        ],
        category: 'trend',
      ));
    } else if (expenseChange < -15) {
      insights.add(FinancialInsight(
        type: InsightType.trend,
        priority: InsightPriority.positive,
        title: 'Spending Decreased ${expenseChange.abs().toStringAsFixed(0)}%',
        description:
            'Your expenses this month (${CurrencyFormatter.format(currentExpense)}) are lower than last month.',
        recommendation:
            'Great job! Direct the savings toward your financial goals.',
        impactAmount: lastExpense - currentExpense,
        actionableSteps: [
          'Allocate savings to debt or investments',
          'Maintain these spending habits',
        ],
        category: 'trend',
      ));
    }
  }

  /// Generate general recommendations based on overall picture
  static void _generateRecommendations(List<FinancialInsight> insights) {
    // Count critical and warning insights
    final criticalCount =
        insights.where((i) => i.priority == InsightPriority.critical).length;
    final warningCount =
        insights.where((i) => i.priority == InsightPriority.warning).length;

    if (criticalCount > 3) {
      insights.add(FinancialInsight(
        type: InsightType.recommendation,
        priority: InsightPriority.critical,
        title: 'Multiple Critical Issues Require Attention',
        description:
            'You have $criticalCount critical issues that need immediate attention.',
        recommendation:
            'Focus on one issue at a time, starting with the most urgent.',
        impactAmount: null,
        actionableSteps: [
          'Address cash flow issues first',
          'Then tackle overdue debts',
          'Finally, work on building emergency savings',
          'Don\'t try to fix everything at once',
        ],
        category: 'general',
      ));
    }
  }

  /// Format category for display
  static String _formatCategory(String category) {
    return category
        .split('_')
        .map((part) => part[0].toUpperCase() + part.substring(1))
        .join(' ');
  }
}

/// Financial Insight Model
class FinancialInsight {
  final InsightType type;
  final InsightPriority priority;
  final String title;
  final String description;
  final String recommendation;
  final double? impactAmount;
  final List<String> actionableSteps;
  final String category;
  final String? entityId;
  final int? healthScore;
  final double? incomeStability;
  final double? savingsRateBreakdown;
  final double? debtManagement;
  final double? budgetDiscipline;

  const FinancialInsight({
    required this.type,
    required this.priority,
    required this.title,
    required this.description,
    required this.recommendation,
    this.impactAmount,
    required this.actionableSteps,
    required this.category,
    this.entityId,
    this.healthScore,
    this.incomeStability,
    this.savingsRateBreakdown,
    this.debtManagement,
    this.budgetDiscipline,
  });

  /// Get icon for the insight type
  String getIconName() {
    switch (type) {
      case InsightType.cashFlow:
        return 'payments';
      case InsightType.spending:
        return 'shopping_cart';
      case InsightType.savings:
        return 'savings';
      case InsightType.investment:
        return 'trending_up';
      case InsightType.debt:
        return 'account_balance_wallet';
      case InsightType.budget:
        return 'pie_chart';
      case InsightType.income:
        return 'attach_money';
      case InsightType.health:
        return 'favorite';
      case InsightType.trend:
        return 'show_chart';
      case InsightType.recommendation:
        return 'lightbulb';
    }
  }

  /// Get color for priority
  String getColorHex() {
    switch (priority) {
      case InsightPriority.critical:
        return '#F44336'; // Red
      case InsightPriority.warning:
        return '#FF9800'; // Orange
      case InsightPriority.suggestion:
        return '#2196F3'; // Blue
      case InsightPriority.positive:
        return '#4CAF50'; // Green
      case InsightPriority.info:
        return '#9E9E9E'; // Grey
    }
  }
}

/// Insight Types
enum InsightType {
  cashFlow,
  spending,
  savings,
  investment,
  debt,
  budget,
  income,
  health,
  trend,
  recommendation,
}

/// Insight Priority Levels
enum InsightPriority {
  critical, // Urgent action needed
  warning, // Should address soon
  suggestion, // Nice to have
  positive, // Good news
  info, // Informational
}

class Color {
  final int value;
  const Color(int value) : this.value = value;
}
