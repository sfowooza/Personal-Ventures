import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../services/database/financial_years_table.dart';
import '../providers/financial_year_provider.dart';
import 'widgets/create_financial_year_dialog.dart';
import 'widgets/financial_year_card.dart';
import 'widgets/close_year_dialog.dart';
import 'widgets/year_detail_bottom_sheet.dart';

/// Screen displaying all financial years
/// Users can view, create, close, and analyze financial years
class FinancialYearsScreen extends ConsumerStatefulWidget {
  const FinancialYearsScreen({super.key});

  @override
  ConsumerState<FinancialYearsScreen> createState() => _FinancialYearsScreenState();
}

class _FinancialYearsScreenState extends ConsumerState<FinancialYearsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(financialYearsNotifierProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: theme.colorScheme.primary,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Financial Years',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      theme.colorScheme.primary,
                      theme.colorScheme.primary.withOpacity(0.8),
                    ],
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.calendar_today,
                    size: 64,
                    color: Colors.white.withOpacity(0.2),
                  ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.info_outline, color: Colors.white),
                tooltip: 'About Financial Years',
                onPressed: () => _showInfoDialog(context),
              ),
            ],
          ),

          // Content
          SliverToBoxAdapter(
            child: state.isLoading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(48),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : state.error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              const Icon(Icons.error_outline, size: 64, color: Colors.red),
                              const SizedBox(height: 16),
                              Text(
                                'Error loading financial years',
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                state.error!,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.error,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton(
                                onPressed: () => ref.read(financialYearsNotifierProvider.notifier).refresh(),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : state.years.isEmpty
                        ? _buildEmptyState(context, theme)
                        : _buildYearsList(context, theme, state),
          ),
        ],
      ),

      // FAB to create new financial year
      floatingActionButton: state.activeYear == null
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateYearDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Create Financial Year'),
              backgroundColor: theme.colorScheme.primary,
            )
              .animate()
              .fadeIn(duration: AppTheme.normalAnimation)
              .scale(
                begin: const Offset(0.8, 0.8),
                end: const Offset(1.0, 1.0),
                curve: AppTheme.easeOutCurve,
                duration: AppTheme.normalAnimation,
              )
          : null,
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 80,
            color: theme.colorScheme.outline.withOpacity(0.5),
          ),
          const SizedBox(height: 24),
          Text(
            'No Financial Years Yet',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Create a financial year to start tracking your financial performance over time.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton.icon(
            onPressed: () => _showCreateYearDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Create Financial Year'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 16,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearsList(BuildContext context, ThemeData theme, FinancialYearsState state) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Active Year Section
          if (state.activeYear != null) ...[
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'ACTIVE',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                )
                    .animate()
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1.0, 1.0),
                      curve: AppTheme.easeOutCurve,
                      duration: AppTheme.normalAnimation,
                    ),
                const SizedBox(width: 12),
                Text(
                  'Current Financial Year',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            FinancialYearCard(
              year: state.activeYear!,
              summary: state.activeYearSummary,
              isActive: true,
              onTap: () => _showYearDetail(context, state.activeYear!),
              onClose: () => _showCloseYearDialog(context, state.activeYear!),
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 32),
          ],

          // Closed/Archived Years Section
          if (state.years.any((y) => y.status != FinancialYearStatus.active.name)) ...[
            Row(
              children: [
                Icon(
                  Icons.archive_outlined,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(
                  'Closed Years',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${state.years.where((y) => y.status != FinancialYearStatus.active.name).length}',
                    style: theme.textTheme.bodySmall,
                  ),
                )
                    .animate()
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .scale(
                      begin: const Offset(0.8, 0.8),
                      end: const Offset(1.0, 1.0),
                      curve: AppTheme.easeOutCurve,
                      duration: AppTheme.normalAnimation,
                    ),
              ],
            ),
            const SizedBox(height: 16),
            ...state.years
                .where((y) => y.status != FinancialYearStatus.active.name)
                .toList()
                .asMap()
                .entries
                .map((entry) {
              final index = entry.key;
              final year = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: FinancialYearCard(
                  year: year,
                  summary: state.years
                      .where((s) => s.id == year.id)
                      .map<FinancialYearSummary?>((y) => null)
                      .firstOrNull,
                  onTap: () => _showYearDetail(context, year),
                  onDelete: () => _confirmDeleteYear(context, year),
                )
                    .animate(delay: (index * 80).ms)
                    .fadeIn(duration: AppTheme.normalAnimation)
                    .slideX(
                        begin: -0.2, end: 0, duration: 300.ms, curve: Curves.easeOutCubic),
              );
            }),
          ],
        ],
      ),
    );
  }

  void _showCreateYearDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CreateFinancialYearDialog(
        onCreated: () {
          ref.read(financialYearsNotifierProvider.notifier).refresh();
        },
      ),
    );
  }

  void _showCloseYearDialog(BuildContext context, dynamic year) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CloseYearDialog(
        year: year,
        onClosed: () {
          ref.read(financialYearsNotifierProvider.notifier).refresh();
        },
      ),
    );
  }

  void _showYearDetail(BuildContext context, dynamic year) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => YearDetailBottomSheet(year: year),
    );
  }

  void _confirmDeleteYear(BuildContext context, dynamic year) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Financial Year'),
        content: Text(
          'Are you sure you want to delete "${year.name}"? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final success = await ref
                  .read(financialYearsNotifierProvider.notifier)
                  .deleteFinancialYear(year.id);
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(success
                      ? 'Financial year deleted'
                      : 'Failed to delete financial year'),
                  backgroundColor: success ? Colors.green : Colors.red,
                ),
              );
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.info_outline, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            const Text('About Financial Years'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Financial years help you track and analyze your financial performance over specific periods.',
                style: TextStyle(fontSize: 14),
              ),
              SizedBox(height: 16),
              Text(
                'Key Features:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              BulletText('Create custom financial year periods'),
              BulletText('View monthly breakdowns of income and expenses'),
              BulletText('Close years to archive and encrypt all data'),
              BulletText('Compare performance across different years'),
              BulletText('Export historical financial data'),
              SizedBox(height: 16),
              Text(
                'Security:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              SizedBox(height: 8),
              Text(
                'All closed financial year data is encrypted using AES-256 encryption and stored securely.',
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}

class BulletText extends StatelessWidget {
  final String text;

  const BulletText(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 14)),
          Expanded(
            child: Text(text, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
