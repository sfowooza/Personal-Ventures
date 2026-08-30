import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/search_provider.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/enums.dart';

// Provider for SearchProvider
final searchNotifier = ChangeNotifierProvider((ref) => SearchProvider());

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    // Auto-focus search field
    Future.delayed(const Duration(milliseconds: 100), () {
      _searchFocusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final searchProvider = ref.watch(searchNotifier);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            // Search Header
            _buildSearchHeader(context, theme, searchProvider),

            // Content
            Expanded(
              child: searchProvider.isLoading
                  ? _buildLoadingState(theme)
                  : searchProvider.hasQuery
                      ? _buildSearchResults(context, theme, searchProvider)
                      : _buildInitialContent(context, theme, searchProvider),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchHeader(BuildContext context, ThemeData theme, SearchProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.shadow.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Bar
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    decoration: InputDecoration(
                      hintText: 'Search transactions, amounts, dates...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      suffixIcon: provider.hasQuery
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(searchNotifier).clearSearch();
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        ref.read(searchNotifier).search(value);
                      }
                    },
                  ).animate().fadeIn().slideX(begin: -0.2, end: 0),
                ),
              ),
              if (provider.hasQuery) ...[
                const SizedBox(width: 12),
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: IconButton(
                    icon: Icon(
                      Icons.filter_list,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                    onPressed: () => _showFilterSheet(context, provider),
                  ).animate().fadeIn(delay: 100.ms).scale(),
                ),
              ],
            ],
          ),

          // Filter Chips (when search is active)
          if (provider.hasQuery && provider.filter.hasFilters) ...[
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(context, provider),
                  const SizedBox(width: 8),
                  if (provider.filter.startDate != null || provider.filter.endDate != null)
                    _buildDateRangeChip(context, provider),
                  const SizedBox(width: 8),
                  if (provider.filter.minAmount != null || provider.filter.maxAmount != null)
                    _buildAmountRangeChip(context, provider),
                  const SizedBox(width: 8),
                  if (provider.filter.categories.isNotEmpty)
                    _buildCategoriesChip(context, provider),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip(BuildContext context, SearchProvider provider) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _getScopeIcon(provider.filter.scope),
            size: 16,
            color: theme.colorScheme.onPrimaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            _getScopeLabel(provider.filter.scope),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateRangeChip(BuildContext context, SearchProvider provider) {
    final theme = Theme.of(context);
    String label = '';
    if (provider.filter.startDate != null && provider.filter.endDate != null) {
      label = '${DateFormat('MMM d').format(provider.filter.startDate!)} - ${DateFormat('MMM d').format(provider.filter.endDate!)}';
    } else if (provider.filter.startDate != null) {
      label = 'After ${DateFormat('MMM d').format(provider.filter.startDate!)}';
    } else if (provider.filter.endDate != null) {
      label = 'Before ${DateFormat('MMM d').format(provider.filter.endDate!)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.calendar_today,
            size: 16,
            color: theme.colorScheme.onSecondaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAmountRangeChip(BuildContext context, SearchProvider provider) {
    final theme = Theme.of(context);
    String label = '';
    if (provider.filter.minAmount != null && provider.filter.maxAmount != null) {
      label = '${CurrencyFormatter.format(provider.filter.minAmount!)} - ${CurrencyFormatter.format(provider.filter.maxAmount!)}';
    } else if (provider.filter.minAmount != null) {
      label = 'Above ${CurrencyFormatter.format(provider.filter.minAmount!)}';
    } else if (provider.filter.maxAmount != null) {
      label = 'Below ${CurrencyFormatter.format(provider.filter.maxAmount!)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.attach_money,
            size: 16,
            color: theme.colorScheme.onTertiaryContainer,
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onTertiaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoriesChip(BuildContext context, SearchProvider provider) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.category,
            size: 16,
          ),
          const SizedBox(width: 4),
          Text(
            '${provider.filter.categories.length} ${provider.filter.categories.length == 1 ? 'category' : 'categories'}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onPrimaryContainer,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState(ThemeData theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(
            'Searching...',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInitialContent(BuildContext context, ThemeData theme, SearchProvider provider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Quick Filters
          if (provider.hasHistory) ...[
            Text(
              'Recent Searches',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ).animate().fadeIn().slideY(begin: -0.2, end: 0),
            const SizedBox(height: 12),
            ...provider.history.take(5).map((history) =>
              _buildRecentSearchItem(context, provider, history),
            ),
            const SizedBox(height: 24),

            // Clear History Button
            TextButton.icon(
              onPressed: () => _confirmClearHistory(context, provider),
              icon: const Icon(Icons.history),
              label: const Text('Clear Search History'),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Quick Filters Section
          Text(
            'Quick Filters',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.2, end: 0),
          const SizedBox(height: 16),

          // Date Quick Filters
          _buildQuickFilterSection(
            context,
            theme,
            'Date Range',
            Icons.calendar_today,
            [
              _QuickFilterItem(label: 'Today', value: 'today'),
              _QuickFilterItem(label: 'This Week', value: 'week'),
              _QuickFilterItem(label: 'This Month', value: 'month'),
              _QuickFilterItem(label: 'This Year', value: 'year'),
            ],
            (value) => provider.setQuickDateFilter(value),
          ),

          const SizedBox(height: 24),

          // Amount Quick Filters
          _buildQuickFilterSection(
            context,
            theme,
            'Amount Range',
            Icons.attach_money,
            () {
              final symbol = CurrencyFormatter.getCurrencyInfo().symbol;
              return [
                _QuickFilterItem(label: 'Under ${symbol}100', value: 'under_100'),
                _QuickFilterItem(label: '${symbol}100 - ${symbol}500', value: '100_500'),
                _QuickFilterItem(label: '${symbol}500 - ${symbol}1,000', value: '500_1000'),
                _QuickFilterItem(label: 'Over ${symbol}1,000', value: 'over_1000'),
              ];
            }(),
            (value) => provider.setQuickAmountFilter(value),
          ),

          const SizedBox(height: 24),

          // Search by Type
          Text(
            'Search by Type',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(delay: 300.ms).slideY(begin: -0.2, end: 0),
          const SizedBox(height: 16),

          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.2,
            children: [
              _buildTypeCard(
                context,
                'Income',
                Icons.arrow_downward,
                Colors.green,
                () => _searchByType(context, provider, EntityType.income),
              ),
              _buildTypeCard(
                context,
                'Expenses',
                Icons.arrow_upward,
                Colors.red,
                () => _searchByType(context, provider, EntityType.expense),
              ),
              _buildTypeCard(
                context,
                'Investments',
                Icons.trending_up,
                Colors.blue,
                () => _searchByType(context, provider, EntityType.investment),
              ),
              _buildTypeCard(
                context,
                'Savings',
                Icons.savings,
                Colors.purple,
                () => _searchByType(context, provider, EntityType.savings),
              ),
              _buildTypeCard(
                context,
                'Debts Owed',
                Icons.money_off,
                Colors.orange,
                () => _searchByType(context, provider, EntityType.creditor),
              ),
              _buildTypeCard(
                context,
                'Money Owed',
                Icons.sentiment_satisfied,
                Colors.teal,
                () => _searchByType(context, provider, EntityType.debtor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecentSearchItem(BuildContext context, SearchProvider provider, SearchHistory history) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: ListTile(
        leading: Icon(
          Icons.history,
          color: theme.colorScheme.primary,
        ),
        title: Text(history.query),
        subtitle: Text('${history.resultCount} results'),
        trailing: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => provider.removeFromHistory(history.query),
        ),
        onTap: () {
          _searchController.text = history.query;
          provider.searchRecent(history.query);
        },
      ),
    );
  }

  Widget _buildQuickFilterSection(
    BuildContext context,
    ThemeData theme,
    String title,
    IconData icon,
    List<_QuickFilterItem> items,
    Function(String) onSelected,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: items.map((item) =>
            FilterChip(
              label: Text(item.label),
              selected: false,
              onSelected: (_) => onSelected(item.value),
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              selectedColor: theme.colorScheme.primaryContainer,
            ),
          ).toList(),
        ),
      ],
    );
  }

  Widget _buildTypeCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: color.withValues(alpha: 0.3),
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: color,
              size: 32,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchResults(BuildContext context, ThemeData theme, SearchProvider provider) {
    if (provider.errorMessage != null) {
      return _buildErrorState(context, theme, provider.errorMessage!);
    }

    if (!provider.hasResults) {
      return _buildEmptyState(context, theme, provider);
    }

    final resultCounts = provider.getResultCounts();
    final totalAmount = provider.getTotalAmount();

    return Column(
      children: [
        // Results Summary
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                theme.colorScheme.primary,
                theme.colorScheme.primary.withOpacity(0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${provider.results.length} Results',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  PopupMenuButton<SearchSortOption>(
                    initialValue: provider.sortOption,
                    icon: const Icon(Icons.sort, color: Colors.white),
                    color: theme.colorScheme.surface,
                    onSelected: (option) {
                      provider.updateSortOption(option);
                    },
                    itemBuilder: (context) => [
                      const PopupMenuItem(
                        value: SearchSortOption.relevance,
                        child: Text('Relevance'),
                      ),
                      const PopupMenuItem(
                        value: SearchSortOption.dateNewest,
                        child: Text('Date (Newest)'),
                      ),
                      const PopupMenuItem(
                        value: SearchSortOption.dateOldest,
                        child: Text('Date (Oldest)'),
                      ),
                      const PopupMenuItem(
                        value: SearchSortOption.amountHighest,
                        child: Text('Amount (Highest)'),
                      ),
                      const PopupMenuItem(
                        value: SearchSortOption.amountLowest,
                        child: Text('Amount (Lowest)'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.monetization_on, color: Colors.white70, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    CurrencyFormatter.format(totalAmount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Result type breakdown
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: resultCounts.entries.map((entry) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${entry.key}: ${entry.value}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ).animate().fadeIn().scale(),

        // Results List
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: provider.results.length,
            itemBuilder: (context, index) {
              final result = provider.results[index];
              return _SearchResultCard(
                result: result,
                onTap: () => _handleResultTap(context, result),
              ).animate(delay: (index * 80).ms)
                  .fadeIn(duration: 300.ms, curve: Curves.easeOutCubic)
                  .slideX(
                      begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme, SearchProvider provider) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            size: 64,
            color: theme.colorScheme.outlineVariant,
          ).animate().scale(),
          const SizedBox(height: 16),
          Text(
            'No results found',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try different keywords or filters',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          if (provider.filter.hasFilters)
            ElevatedButton.icon(
              onPressed: () {
                provider.updateFilter(const SearchFilter());
              },
              icon: const Icon(Icons.filter_alt_off),
              label: const Text('Clear Filters'),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ThemeData theme, String error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: theme.colorScheme.error,
          ),
          const SizedBox(height: 16),
          Text(
            'Search Error',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _showFilterSheet(BuildContext context, SearchProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _FilterSheet(
        currentFilter: provider.filter,
        onFilterChanged: (newFilter) {
          provider.updateFilter(newFilter);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _confirmClearHistory(BuildContext context, SearchProvider provider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Search History'),
        content: const Text('Are you sure you want to clear all search history?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              provider.clearHistory();
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _searchByType(BuildContext context, SearchProvider provider, EntityType type) {
    _searchController.clear();
    provider.searchByType(type, '');
    _searchFocusNode.requestFocus();
  }

  void _handleResultTap(BuildContext context, SearchResult result) {
    // Handle tap on search result
    // This could navigate to detail pages or open edit dialogs
    switch (result.type) {
      case EntityType.income:
        // Navigate to income detail or show edit sheet
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Income: ${result.title}')),
        );
        break;
      case EntityType.expense:
        // Navigate to expense detail or show edit sheet
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Expense: ${result.title}')),
        );
        break;
      default:
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${result.type.name}: ${result.title}')),
        );
    }
  }

  IconData _getScopeIcon(SearchScope scope) {
    switch (scope) {
      case SearchScope.all:
        return Icons.search;
      case SearchScope.income:
        return Icons.arrow_downward;
      case SearchScope.expenses:
        return Icons.arrow_upward;
      case SearchScope.investments:
        return Icons.trending_up;
      case SearchScope.savings:
        return Icons.savings;
      case SearchScope.debts:
        return Icons.money_off;
    }
  }

  String _getScopeLabel(SearchScope scope) {
    switch (scope) {
      case SearchScope.all:
        return 'All';
      case SearchScope.income:
        return 'Income';
      case SearchScope.expenses:
        return 'Expenses';
      case SearchScope.investments:
        return 'Investments';
      case SearchScope.savings:
        return 'Savings';
      case SearchScope.debts:
        return 'Debts';
    }
  }
}

class _SearchResultCard extends StatelessWidget {
  final SearchResult result;
  final VoidCallback onTap;

  const _SearchResultCard({
    required this.result,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _getTypeColor(result.type).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _getTypeIcon(result.type),
                  color: _getTypeColor(result.type),
                ),
              ),
              const SizedBox(width: 16),

              // Content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      result.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (result.subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        result.subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (result.category != null) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              result.category!,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onPrimaryContainer,
                                fontSize: 10,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Icon(
                          Icons.calendar_today,
                          size: 12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          DateFormat('MMM d, yyyy').format(result.date),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Amount
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.format(result.amount),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getTypeColor(result.type),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.secondaryContainer,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      _getTypeDisplayName(result.type),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getTypeColor(EntityType type) {
    switch (type) {
      case EntityType.income:
        return Colors.green;
      case EntityType.expense:
        return Colors.red;
      case EntityType.investment:
        return Colors.blue;
      case EntityType.savings:
        return Colors.purple;
      case EntityType.creditor:
        return Colors.orange;
      case EntityType.debtor:
        return Colors.teal;
      case EntityType.business:
        return Colors.cyan;
    }
  }

  IconData _getTypeIcon(EntityType type) {
    switch (type) {
      case EntityType.income:
        return Icons.arrow_downward;
      case EntityType.expense:
        return Icons.arrow_upward;
      case EntityType.investment:
        return Icons.trending_up;
      case EntityType.savings:
        return Icons.savings;
      case EntityType.creditor:
        return Icons.money_off;
      case EntityType.debtor:
        return Icons.sentiment_satisfied;
      case EntityType.business:
        return Icons.business;
    }
  }

  String _getTypeDisplayName(EntityType type) {
    switch (type) {
      case EntityType.income:
        return 'Income';
      case EntityType.expense:
        return 'Expense';
      case EntityType.investment:
        return 'Investment';
      case EntityType.savings:
        return 'Savings';
      case EntityType.creditor:
        return 'Debt Owed';
      case EntityType.debtor:
        return 'Money Owed';
      case EntityType.business:
        return 'Business';
    }
  }
}

class _FilterSheet extends StatefulWidget {
  final SearchFilter currentFilter;
  final Function(SearchFilter) onFilterChanged;

  const _FilterSheet({
    required this.currentFilter,
    required this.onFilterChanged,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late SearchFilter _filter;

  @override
  void initState() {
    super.initState();
    _filter = widget.currentFilter;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 24),
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          Text(
            'Search Filters',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),

          // Scope Filter
          Text(
            'Search Scope',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: SearchScope.values.map((scope) {
              return FilterChip(
                label: Text(_getScopeLabel(scope)),
                selected: _filter.scope == scope,
                onSelected: (selected) {
                  setState(() {
                    _filter = _filter.copyWith(scope: scope);
                  });
                },
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                selectedColor: theme.colorScheme.primaryContainer,
              );
            }).toList(),
          ),

          const SizedBox(height: 24),

          // Date Range Filter
          Text(
            'Date Range',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _selectDate(context, true),
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _filter.startDate != null
                        ? DateFormat('MMM d, yyyy').format(_filter.startDate!)
                        : 'Start Date',
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _selectDate(context, false),
                  icon: const Icon(Icons.calendar_today),
                  label: Text(
                    _filter.endDate != null
                        ? DateFormat('MMM d, yyyy').format(_filter.endDate!)
                        : 'End Date',
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Amount Range Filter
          Text(
            'Amount Range',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Min Amount',
                    prefixText: CurrencyFormatter.getCurrencyInfo().symbol,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    final amount = double.tryParse(value);
                    setState(() {
                      _filter = _filter.copyWith(minAmount: amount);
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Max Amount',
                    prefixText: CurrencyFormatter.getCurrencyInfo().symbol,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    final amount = double.tryParse(value);
                    setState(() {
                      _filter = _filter.copyWith(maxAmount: amount);
                    });
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _filter = const SearchFilter();
                    });
                  },
                  child: const Text('Clear All'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    widget.onFilterChanged(_filter);
                  },
                  child: const Text('Apply Filters'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, bool isStartDate) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      setState(() {
        if (isStartDate) {
          _filter = _filter.copyWith(startDate: picked);
        } else {
          _filter = _filter.copyWith(endDate: picked);
        }
      });
    }
  }

  String _getScopeLabel(SearchScope scope) {
    switch (scope) {
      case SearchScope.all:
        return 'All';
      case SearchScope.income:
        return 'Income';
      case SearchScope.expenses:
        return 'Expenses';
      case SearchScope.investments:
        return 'Investments';
      case SearchScope.savings:
        return 'Savings';
      case SearchScope.debts:
        return 'Debts';
    }
  }
}

class _QuickFilterItem {
  final String label;
  final String value;

  _QuickFilterItem({
    required this.label,
    required this.value,
  });
}