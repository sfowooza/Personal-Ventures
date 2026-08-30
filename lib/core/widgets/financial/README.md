# Financial Widgets

Advanced financial components for the Ventures Personal Finance Tracker Flutter app.

## Overview

This package provides 7 specialized widgets designed for financial applications, with features like currency formatting, transaction display, budget tracking, and financial summaries.

## Widgets

### 1. Currency Input Widget

A sophisticated input field for financial amounts with automatic formatting and validation.

**Features:**
- Automatic currency symbol prefix based on selected currency
- Thousand separator formatting
- Decimal handling based on currency settings
- Input validation with min/max amounts
- Real-time formatting and validation
- Clear button functionality
- Customizable styling and behavior

**Usage:**
```dart
CurrencyInputWidget(
  currencyCode: 'UGX',
  controller: _amountController,
  label: 'Amount',
  hint: '0.00',
  minAmount: 1000,
  maxAmount: 10000000,
  onChanged: (amount) {
    // Handle amount change
  },
)
```

**Props:**
- `currencyCode` - Currency code (e.g., 'UGX', 'USD')
- `controller` - TextEditingController for programmatic control
- `initialValue` - Initial amount value
- `onChanged` - Callback when amount changes
- `minAmount` - Minimum allowed amount
- `maxAmount` - Maximum allowed amount
- `showClearButton` - Show clear button when not empty
- `enabled` - Enable/disable input
- `autoFocus` - Auto-focus on mount

---

### 2. Transaction Item Widget

Display individual transactions with swipe actions and expandable details.

**Features:**
- Category icon with dynamic color coding
- Description and date display
- Amount with color coding (green for income, red for expense)
- Swipe actions (edit, delete, duplicate)
- Expansion for additional details
- Recurring transaction indicator
- Tags display
- Animated entry effects

**Usage:**
```dart
TransactionItemWidget(
  id: 1,
  description: 'Grocery shopping',
  amount: 50000,
  date: DateTime.now(),
  category: 'Food',
  type: 'expense',
  isRecurring: false,
  tags: ['weekly', 'essential'],
  onEdit: () => print('Edit'),
  onDelete: () => print('Delete'),
  onTap: () => print('Tapped'),
)
```

**Props:**
- `id` - Unique transaction ID
- `description` - Transaction description
- `amount` - Transaction amount
- `date` - Transaction date
- `category` - Expense category
- `type` - 'income' or 'expense'
- `isRecurring` - Show recurring indicator
- `tags` - List of tags to display
- `onEdit` - Edit action callback
- `onDelete` - Delete action callback
- `onTap` - Tap callback
- `enableSwipe` - Enable swipe actions

---

### 3. Budget Progress Widget

Display budget progress with animated progress bar and warning colors.

**Features:**
- Linear progress bar with smooth animation
- Percentage display
- Warning colors based on budget usage
- Animated progress updates
- Customizable warning/danger thresholds
- Amount breakdown (spent, budget, remaining)
- Status indicators

**Usage:**
```dart
BudgetProgressWidget(
  budgetAmount: 500000,
  spentAmount: 350000,
  category: 'Food',
  period: 'Monthly',
  warningThreshold: 0.8, // 80%
  dangerThreshold: 0.95, // 95%
  onTap: () => print('Tapped'),
)
```

**Props:**
- `budgetAmount` - Total budget amount
- `spentAmount` - Amount spent
- `category` - Budget category name
- `period` - Budget period (e.g., 'Monthly')
- `warningThreshold` - Warning threshold (0.0 to 1.0)
- `dangerThreshold` - Danger threshold (0.0 to 1.0)
- `showDetails` - Show detailed breakdown
- `showPercentage` - Show percentage display
- `onTap` - Tap callback

---

### 4. Category Selector Widget

Select categories with grid/list view, search, and filtering.

**Features:**
- Grid and list view modes
- Search and filter functionality
- Category icons with color coding
- Multi-select support
- Grouped by type (income/expense)
- Recent categories section
- Custom category support

**Usage:**
```dart
CategorySelectorWidget(
  isIncome: false,
  selectedExpenseCategory: ExpenseCategory.food,
  onExpenseCategorySelected: (category) {
    print('Selected: $category');
  },
  showSearch: true,
  showRecent: true,
  recentCategories: ['Food', 'Transport'],
  gridView: true,
)
```

**Props:**
- `isIncome` - Select income or expense categories
- `selectedExpenseCategory` - Currently selected expense category
- `selectedIncomeCategory` - Currently selected income category
- `onExpenseCategorySelected` - Expense category selection callback
- `onIncomeCategorySelected` - Income category selection callback
- `multiSelect` - Enable multi-select mode
- `showSearch` - Show search bar
- `showRecent` - Show recent categories
- `gridView` - Use grid view (vs list view)
- `allowCustom` - Allow custom category creation

---

### 5. Date Range Picker Widget

Select date ranges with preset options and custom calendar.

**Features:**
- Preset date ranges (Today, Yesterday, Week, Month, Year)
- Custom date range selection with calendar
- Visual range display
- Quick select functionality
- Range validation
- Compact mode for limited space

**Usage:**
```dart
DateRangePickerWidget(
  startDate: DateTime.now().subtract(Duration(days: 7)),
  endDate: DateTime.now(),
  onDateRangeChanged: (start, end) {
    print('Range: $start to $end');
  },
  showCalendarPreview: true,
  allowCustomRange: true,
  compactMode: false,
)
```

**Props:**
- `startDate` - Selected start date
- `endDate` - Selected end date
- `onDateRangeChanged` - Range selection callback
- `presets` - Custom preset ranges
- `showCalendarPreview` - Show calendar preview
- `allowCustomRange` - Allow custom range selection
- `compactMode` - Compact layout mode
- `maxDaysRange` - Maximum range in days

---

### 6. Amount Range Widget

Select amount ranges with dual slider and manual inputs.

**Features:**
- Dual range slider for min/max selection
- Manual input fields for precise values
- Visual feedback and range display
- Preset amount ranges
- Validation and error handling
- Currency formatting support

**Usage:**
```dart
AmountRangeWidget(
  minAmount: 10000,
  maxAmount: 500000,
  absoluteMin: 0,
  absoluteMax: 1000000,
  onRangeChanged: (min, max) {
    print('Range: $min to $max');
  },
  currencyCode: 'UGX',
  showPresets: true,
  showInputs: true,
  showSlider: true,
)
```

**Props:**
- `minAmount` - Currently selected minimum
- `maxAmount` - Currently selected maximum
- `absoluteMin` - Absolute minimum allowed
- `absoluteMax` - Absolute maximum allowed
- `onRangeChanged` - Range change callback
- `presets` - Custom preset ranges
- `currencyCode` - Currency code for formatting
- `showPresets` - Show preset buttons
- `showInputs` - Show manual input fields
- `showSlider` - Show range slider

---

### 7. Financial Summary Widget

Comprehensive financial overview with trends and period selection.

**Features:**
- Total income display with trend indicator
- Total expenses display with trend indicator
- Net worth calculation and display
- Period selector (daily, weekly, monthly, yearly)
- Visual trend indicators (up/down arrows)
- Percentage change indicators
- Additional stats (savings, investments, debts)
- Animated counters

**Usage:**
```dart
FinancialSummaryWidget(
  totalIncome: 5000000,
  totalExpenses: 3500000,
  savings: 1000000,
  investments: 2000000,
  previousIncome: 4500000,
  previousExpenses: 3200000,
  period: 'monthly',
  onPeriodChanged: (period) {
    print('Period: $period');
  },
  showTrends: true,
  showNetWorth: true,
  currencyCode: 'UGX',
)
```

**Props:**
- `totalIncome` - Total income amount
- `totalExpenses` - Total expenses amount
- `savings` - Savings amount
- `investments` - Investments amount
- `debts` - Debts amount
- `previousIncome` - Previous period income (for trends)
- `previousExpenses` - Previous period expenses (for trends)
- `period` - Current period
- `onPeriodChanged` - Period change callback
- `showTrends` - Show trend indicators
- `showNetWorth` - Show net worth card
- `showSavings` - Show savings stat
- `showInvestments` - Show investments stat
- `showDebts` - Show debts stat
- `compactMode` - Compact layout mode

---

## Integration with App

All widgets are designed to work seamlessly with:

- **CurrencyFormatter** - Automatic currency formatting
- **ExpenseCategory/IncomeType enums** - Built-in category support
- **AppTheme** - Consistent styling
- **AppColors** - Color scheme integration
- **DateUtils** - Date formatting utilities

## Best Practices

1. **Currency Support**: Always provide `currencyCode` to ensure proper formatting
2. **Validation**: Use min/max parameters for input validation
3. **Callbacks**: Implement proper callbacks for user interactions
4. **Loading States**: Handle loading states when fetching data
5. **Error Handling**: Display appropriate error messages for invalid inputs
6. **Responsive Design**: Use compact modes for smaller screens
7. **Accessibility**: All widgets include proper semantic labels

## Example: Complete Transaction List

```dart
ListView.builder(
  itemCount: transactions.length,
  itemBuilder: (context, index) {
    final transaction = transactions[index];
    return TransactionItemWidget(
      id: transaction.id,
      description: transaction.description,
      amount: transaction.amount,
      date: transaction.date,
      category: transaction.category,
      type: transaction.type,
      isRecurring: transaction.isRecurring,
      tags: transaction.tags,
      onTap: () => _showTransactionDetails(transaction),
      onEdit: () => _editTransaction(transaction),
      onDelete: () => _deleteTransaction(transaction.id),
    );
  },
)
```

## Customization

All widgets support extensive customization through:

- Color schemes
- Layout modes (compact/standard)
- Feature toggles (show/hide elements)
- Styling parameters (padding, borders, etc.)
- Custom callbacks for all interactions

## Performance

- Widgets use `const` constructors where possible
- Animated widgets use efficient animation controllers
- List-based widgets implement proper item recycling
- All animations use hardware acceleration

## Dependencies

The financial widgets depend on:

- `flutter_animate` - Smooth animations
- `flutter_slidable` - Swipe actions
- `intl` - Number formatting
- Internal utilities (CurrencyFormatter, DateUtils, etc.)

## License

Part of the Ventures Personal Finance Tracker project.