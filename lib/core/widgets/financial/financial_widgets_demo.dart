import 'package:flutter/material.dart';
import '../../../core/constants/enums.dart';
import 'currency_input_widget.dart';
import 'transaction_item_widget.dart';
import 'budget_progress_widget.dart';
import 'category_selector_widget.dart';
import 'date_range_picker_widget.dart';
import 'amount_range_widget.dart';
import 'financial_summary_widget.dart';

/// Demo page showcasing all financial widgets
///
/// This widget demonstrates the usage and features of all 7 financial widgets
/// in a single scrollable page for easy preview and testing.
class FinancialWidgetsDemo extends StatefulWidget {
  const FinancialWidgetsDemo({super.key});

  @override
  State<FinancialWidgetsDemo> createState() => _FinancialWidgetsDemoState();
}

class _FinancialWidgetsDemoState extends State<FinancialWidgetsDemo> {
  // Demo data
  final TextEditingController _amountController = TextEditingController();
  ExpenseCategory? _selectedCategory = ExpenseCategory.food;
  DateTime? _startDate;
  DateTime? _endDate;
  double _minAmount = 10000;
  double _maxAmount = 500000;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Financial Widgets Demo'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: Colors.grey.shade50,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            _buildSectionHeader('Financial Summary Widget'),
            const SizedBox(height: 12),
            FinancialSummaryWidget(
              totalIncome: 5000000,
              totalExpenses: 3500000,
              savings: 1000000,
              investments: 2000000,
              debts: 500000,
              previousIncome: 4500000,
              previousExpenses: 3200000,
              period: 'monthly',
              onPeriodChanged: (period) {
                print('Period changed to: $period');
              },
              currencyCode: 'UGX',
            ),
            const SizedBox(height: 24),

            // Budget Progress
            _buildSectionHeader('Budget Progress Widget'),
            const SizedBox(height: 12),
            BudgetProgressWidget(
              budgetAmount: 500000,
              spentAmount: 350000,
              category: 'Food',
              period: 'Monthly',
              warningThreshold: 0.8,
              dangerThreshold: 0.95,
              onTap: () {
                print('Budget progress tapped');
              },
            ),
            const SizedBox(height: 24),

            // Danger budget example
            BudgetProgressWidget(
              budgetAmount: 200000,
              spentAmount: 195000,
              category: 'Entertainment',
              period: 'Monthly',
              warningThreshold: 0.8,
              dangerThreshold: 0.95,
            ),
            const SizedBox(height: 24),

            // Currency Input
            _buildSectionHeader('Currency Input Widget'),
            const SizedBox(height: 12),
            CurrencyInputWidget(
              currencyCode: 'UGX',
              controller: _amountController,
              label: 'Enter Amount',
              hint: '0.00',
              minAmount: 1000,
              maxAmount: 10000000,
              onChanged: (amount) {
                print('Amount changed: $amount');
              },
            ),
            const SizedBox(height: 24),

            // Transaction Items
            _buildSectionHeader('Transaction Item Widgets'),
            const SizedBox(height: 12),
            TransactionItemWidget(
              id: 1,
              description: 'Grocery shopping at Nakumatt',
              amount: 150000,
              date: DateTime.now(),
              category: 'Food',
              type: 'expense',
              vendor: 'Nakumatt',
              isRecurring: false,
              tags: ['weekly', 'essential'],
              onTap: () => print('Transaction 1 tapped'),
              onEdit: () => print('Edit transaction 1'),
              onDelete: () => print('Delete transaction 1'),
              onDuplicate: () => print('Duplicate transaction 1'),
            ),
            const SizedBox(height: 8),
            TransactionItemWidget(
              id: 2,
              description: 'Monthly salary',
              amount: 2500000,
              date: DateTime.now().subtract(const Duration(days: 5)),
              type: 'income',
              isRecurring: true,
              recurringFrequency: 'Monthly',
              notes: 'Base salary plus performance bonus',
              onTap: () => print('Transaction 2 tapped'),
            ),
            const SizedBox(height: 8),
            TransactionItemWidget(
              id: 3,
              description: 'Fuel for car',
              amount: 80000,
              date: DateTime.now().subtract(const Duration(days: 2)),
              category: 'Transport',
              type: 'expense',
              vendor: 'Shell',
              location: 'Kampala',
              isRecurring: false,
              tags: ['transport', 'monthly'],
            ),
            const SizedBox(height: 24),

            // Category Selector
            _buildSectionHeader('Category Selector Widget'),
            const SizedBox(height: 12),
            CategorySelectorWidget(
              isIncome: false,
              selectedExpenseCategory: _selectedCategory,
              onExpenseCategorySelected: (category) {
                setState(() {
                  _selectedCategory = category;
                });
                print('Selected category: $category');
              },
              showSearch: true,
              showRecent: true,
              recentCategories: ['Food', 'Transport', 'Shopping'],
              gridView: true,
            ),
            const SizedBox(height: 24),

            // Date Range Picker
            _buildSectionHeader('Date Range Picker Widget'),
            const SizedBox(height: 12),
            DateRangePickerWidget(
              startDate: _startDate,
              endDate: _endDate,
              onDateRangeChanged: (start, end) {
                setState(() {
                  _startDate = start;
                  _endDate = end;
                });
                print('Date range: $start to $end');
              },
              showCalendarPreview: true,
              allowCustomRange: true,
              compactMode: false,
            ),
            const SizedBox(height: 24),

            // Compact Date Range Picker
            _buildSectionHeader('Date Range Picker (Compact Mode)'),
            const SizedBox(height: 12),
            DateRangePickerWidget(
              startDate: DateTime.now().subtract(const Duration(days: 7)),
              endDate: DateTime.now(),
              onDateRangeChanged: (start, end) {
                print('Compact date range: $start to $end');
              },
              compactMode: true,
            ),
            const SizedBox(height: 24),

            // Amount Range
            _buildSectionHeader('Amount Range Widget'),
            const SizedBox(height: 12),
            AmountRangeWidget(
              minAmount: _minAmount,
              maxAmount: _maxAmount,
              absoluteMin: 0,
              absoluteMax: 1000000,
              onRangeChanged: (min, max) {
                setState(() {
                  _minAmount = min;
                  _maxAmount = max;
                });
                print('Amount range: $min to $max');
              },
              currencyCode: 'UGX',
              showPresets: true,
              showInputs: true,
              showSlider: true,
            ),
            const SizedBox(height: 24),

            // Interaction Examples
            _buildSectionHeader('Widget Interactions'),
            const SizedBox(height: 12),
            _buildInteractionCards(),
            const SizedBox(height: 40),

            // Footer
            Center(
              child: Text(
                'Financial Widgets Demo - Ventures App',
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey.shade500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildInteractionCards() {
    return Column(
      children: [
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.blue),
                    const SizedBox(width: 8),
                    Text(
                      'Features Overview',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildFeatureItem('Currency Input', 'Auto-formatting, validation, currency support'),
                _buildFeatureItem('Transaction Item', 'Swipe actions, expandable details, color coding'),
                _buildFeatureItem('Budget Progress', 'Animated progress, warning thresholds, status indicators'),
                _buildFeatureItem('Category Selector', 'Grid/list view, search, recent categories'),
                _buildFeatureItem('Date Range Picker', 'Presets, custom calendar, quick select'),
                _buildFeatureItem('Amount Range', 'Dual slider, manual input, preset ranges'),
                _buildFeatureItem('Financial Summary', 'Trends, period selector, comprehensive stats'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.only(top: 6),
            decoration: const BoxDecoration(
              color: Color(0xFF1B17FF),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Helper function to show the demo page
void showFinancialWidgetsDemo(BuildContext context) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const FinancialWidgetsDemo(),
    ),
  );
}