import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/theme/app_theme.dart';

/// Category Selector Widget with grid/list view, search, and filtering
///
/// Features:
/// - Grid and list view modes
/// - Search and filter functionality
/// - Category icons with color coding
/// - Multi-select support
/// - Grouped by type (income/expense)
/// - Recent categories section
class CategorySelectorWidget extends StatefulWidget {
  final bool isIncome;
  final ExpenseCategory? selectedExpenseCategory;
  final IncomeType? selectedIncomeCategory;
  final Function(ExpenseCategory)? onExpenseCategorySelected;
  final Function(IncomeType)? onIncomeCategorySelected;
  final bool multiSelect;
  final List<ExpenseCategory>? multiSelectedExpenses;
  final List<IncomeType>? multiSelectedIncomes;
  final bool showSearch;
  final bool showRecent;
  final List<String>? recentCategories;
  final bool gridView;
  final double? gridItemSize;
  final EdgeInsetsGeometry? padding;
  final bool allowCustom;

  const CategorySelectorWidget({
    super.key,
    this.isIncome = false,
    this.selectedExpenseCategory,
    this.selectedIncomeCategory,
    this.onExpenseCategorySelected,
    this.onIncomeCategorySelected,
    this.multiSelect = false,
    this.multiSelectedExpenses,
    this.multiSelectedIncomes,
    this.showSearch = true,
    this.showRecent = true,
    this.recentCategories,
    this.gridView = true,
    this.gridItemSize,
    this.padding,
    this.allowCustom = false,
  });

  @override
  State<CategorySelectorWidget> createState() => _CategorySelectorWidgetState();
}

class _CategorySelectorWidgetState extends State<CategorySelectorWidget> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _showGrid = true;

  @override
  void initState() {
    super.initState();
    _showGrid = widget.gridView;
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CategoryInfo> _getFilteredCategories() {
    if (widget.isIncome) {
      return IncomeType.values
          .where((type) => type.name.toLowerCase().contains(_searchQuery))
          .map((type) => CategoryInfo(
                name: type.displayName,
                icon: _getIncomeIcon(type),
                color: AppColors.incomeColor,
                value: type,
                isIncome: true,
              ))
          .toList();
    } else {
      return ExpenseCategory.values
          .where((category) => category.displayName.toLowerCase().contains(_searchQuery))
          .map((category) => CategoryInfo(
                name: category.displayName,
                icon: _getExpenseIcon(category),
                color: _getExpenseColor(category),
                value: category,
                isIncome: false,
              ))
          .toList();
    }
  }

  IconData _getIncomeIcon(IncomeType type) {
    switch (type) {
      case IncomeType.salary:
        return Icons.work;
      case IncomeType.freelance:
        return Icons.laptop;
      case IncomeType.sideGig:
        return Icons.timer;
      case IncomeType.investmentReturn:
        return Icons.trending_up;
      case IncomeType.dividend:
        return Icons.attach_money;
      case IncomeType.rental:
        return Icons.home;
      case IncomeType.gift:
        return Icons.card_giftcard;
      case IncomeType.bonus:
        return Icons.stars;
      case IncomeType.commission:
        return Icons.percent;
      case IncomeType.refund:
        return Icons.refresh;
      case IncomeType.other:
        return Icons.more_horiz;
    }
  }

  IconData _getExpenseIcon(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.family:
        return Icons.family_restroom;
      case ExpenseCategory.personal:
        return Icons.person;
      case ExpenseCategory.business:
        return Icons.business;
      case ExpenseCategory.education:
        return Icons.school;
      case ExpenseCategory.healthcare:
        return Icons.medical_services;
      case ExpenseCategory.transport:
        return Icons.directions_car;
      case ExpenseCategory.utilities:
        return Icons.settings;
      case ExpenseCategory.food:
        return Icons.restaurant;
      case ExpenseCategory.entertainment:
        return Icons.movie;
      case ExpenseCategory.shopping:
        return Icons.shopping_cart;
      case ExpenseCategory.investment:
        return Icons.trending_up;
      case ExpenseCategory.charity:
        return Icons.volunteer_activism;
      case ExpenseCategory.taxes:
        return Icons.receipt_long;
      case ExpenseCategory.insurance:
        return Icons.security;
      case ExpenseCategory.debt:
        return Icons.money_off;
      case ExpenseCategory.airtime:
        return Icons.phone_in_talk;
      case ExpenseCategory.data:
        return Icons.wifi;
      case ExpenseCategory.tvSubscription:
        return Icons.tv;
      case ExpenseCategory.mobileMoneyFees:
        return Icons.phone_iphone;
      case ExpenseCategory.schoolFees:
        return Icons.school;
      case ExpenseCategory.other:
        return Icons.more_horiz;
    }
  }

  Color _getExpenseColor(ExpenseCategory category) {
    switch (category) {
      case ExpenseCategory.family:
        return AppColors.familyColor;
      case ExpenseCategory.personal:
        return AppColors.personalColor;
      case ExpenseCategory.business:
        return AppColors.businessColor;
      case ExpenseCategory.education:
        return AppColors.educationColor;
      case ExpenseCategory.healthcare:
        return AppColors.healthcareColor;
      case ExpenseCategory.transport:
        return AppColors.transportColor;
      case ExpenseCategory.utilities:
        return AppColors.utilitiesColor;
      case ExpenseCategory.food:
        return AppColors.foodColor;
      case ExpenseCategory.entertainment:
        return AppColors.entertainmentColor;
      case ExpenseCategory.shopping:
        return AppColors.shoppingColor;
      case ExpenseCategory.investment:
        return AppColors.investmentCategoryColor;
      case ExpenseCategory.charity:
        return AppColors.charityColor;
      case ExpenseCategory.taxes:
        return AppColors.taxesColor;
      case ExpenseCategory.insurance:
        return AppColors.insuranceColor;
      case ExpenseCategory.debt:
        return AppColors.debtCategoryColor;
      case ExpenseCategory.airtime:
        return const Color(0xFFFFC107);
      case ExpenseCategory.data:
        return const Color(0xFF00BCD4);
      case ExpenseCategory.tvSubscription:
        return const Color(0xFF7C4DFF);
      case ExpenseCategory.mobileMoneyFees:
        return const Color(0xFFFF5722);
      case ExpenseCategory.schoolFees:
        return AppColors.businessColor;
      case ExpenseCategory.other:
        return AppColors.otherColor;
    }
  }

  bool _isSelected(CategoryInfo category) {
    if (widget.multiSelect) {
      if (widget.isIncome) {
        return widget.multiSelectedIncomes?.contains(category.value) ?? false;
      } else {
        return widget.multiSelectedExpenses?.contains(category.value) ?? false;
      }
    } else {
      if (widget.isIncome) {
        return widget.selectedIncomeCategory == category.value;
      } else {
        return widget.selectedExpenseCategory == category.value;
      }
    }
  }

  void _onCategorySelected(CategoryInfo category) {
    if (widget.isIncome) {
      widget.onIncomeCategorySelected?.call(category.value as IncomeType);
    } else {
      widget.onExpenseCategorySelected?.call(category.value as ExpenseCategory);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _getFilteredCategories();

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with search and view toggle
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.isIncome ? 'Select Income Category' : 'Select Expense Category',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              // View toggle
              IconButton(
                icon: Icon(_showGrid ? Icons.view_list : Icons.grid_view),
                onPressed: () {
                  setState(() {
                    _showGrid = !_showGrid;
                  });
                },
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Search bar
          if (widget.showSearch)
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search categories...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),

          if (widget.showSearch) const SizedBox(height: 16),

          // Recent categories
          if (widget.showRecent && widget.recentCategories != null && widget.recentCategories!.isNotEmpty) ...[
            Text(
              'Recent',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: widget.recentCategories!.map((recent) {
                final categoryInfo = categories.firstWhere(
                  (c) => c.name == recent,
                  orElse: () => categories.first,
                );
                return _buildCategoryChip(categoryInfo);
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],

          // Categories grid/list
          if (_showGrid)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                childAspectRatio: widget.gridItemSize ?? 1.0,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: categories.length,
              itemBuilder: (context, index) {
                return _buildCategoryCard(categories[index])
                    .animate()
                    .fadeIn(delay: (index * 50).ms, duration: 300.ms)
                    .scale(delay: (index * 50).ms, duration: 300.ms);
              },
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: categories.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, index) {
                return _buildCategoryListTile(categories[index])
                    .animate()
                    .fadeIn(delay: (index * 30).ms, duration: 300.ms)
                    .slideX(begin: 0.1, delay: (index * 30).ms, duration: 300.ms);
              },
            ),

          // Custom category option
          if (widget.allowCustom) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: () {
                // TODO: Implement custom category dialog
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Custom Category'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                side: BorderSide(color: AppColors.primary),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategoryCard(CategoryInfo category) {
    final isSelected = _isSelected(category);

    return GestureDetector(
      onTap: () => _onCategorySelected(category),
      child: Container(
        decoration: BoxDecoration(
          color: isSelected ? category.color.withOpacity(0.15) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? category.color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: category.color.withOpacity(0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                category.icon,
                color: category.color,
                size: 24,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                category.name,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? category.color : Colors.grey.shade700,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.multiSelect && isSelected)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: category.color,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryListTile(CategoryInfo category) {
    final isSelected = _isSelected(category);

    return ListTile(
      leading: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: category.color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          category.icon,
          color: category.color,
        ),
      ),
      title: Text(
        category.name,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          color: isSelected ? category.color : Colors.black87,
        ),
      ),
      trailing: widget.multiSelect
          ? Checkbox(
              value: isSelected,
              onChanged: (_) => _onCategorySelected(category),
              activeColor: category.color,
            )
          : isSelected
              ? Icon(Icons.check_circle, color: category.color)
              : null,
      onTap: () => _onCategorySelected(category),
    );
  }

  Widget _buildCategoryChip(CategoryInfo category) {
    final isSelected = _isSelected(category);

    return FilterChip(
      label: Text(category.name),
      avatar: Icon(category.icon, size: 18, color: category.color),
      selected: isSelected,
      onSelected: (_) => _onCategorySelected(category),
      selectedColor: category.color.withOpacity(0.15),
      backgroundColor: Colors.grey.shade100,
      checkmarkColor: category.color,
      labelStyle: TextStyle(
        color: isSelected ? category.color : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? category.color : Colors.grey.shade300,
      ),
    );
  }
}

class CategoryInfo {
  final String name;
  final IconData icon;
  final Color color;
  final dynamic value;
  final bool isIncome;

  CategoryInfo({
    required this.name,
    required this.icon,
    required this.color,
    required this.value,
    required this.isIncome,
  });
}