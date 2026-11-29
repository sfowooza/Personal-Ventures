import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/animations/animation_utils.dart';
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
  ConsumerState<FinancialYearsScreen> createState() =>
      _FinancialYearsScreenState();
}

class _FinancialYearsScreenState extends ConsumerState<FinancialYearsScreen> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(financialYearsNotifierProvider);
    final reduceMotion = useReducedMotion(context);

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
                          padding: const EdgeInsets.all(AppTheme.screenPadding),
                          child: Column(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.errorContainer,
                                  borderRadius:
                                      BorderRadius.circular(AppTheme.radiusLg),
                                ),
                                child: Icon(
                                  Icons.error_outline,
                                  size: 34,
                                  color: theme.colorScheme.error,
                                ),
                              ),
                              const SizedBox(height: AppTheme.spaceXl),
                              Text(
                                'Error loading financial years',
                                style: AppTextStyles.headline(context),
                              ),
                              const SizedBox(height: AppTheme.spaceSm),
                              Text(
                                state.error!,
                                style: AppTextStyles.body(context).copyWith(
                                  color: theme.colorScheme.error,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: AppTheme.spaceMd),
                              ElevatedButton(
                                onPressed: () => ref
                                    .read(
                                        financialYearsNotifierProvider.notifier)
                                    .refresh(),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : state.years.isEmpty
                        ? _buildEmptyState(context, theme)
                        : _buildYearsList(context, theme, state, reduceMotion),
          ),
        ],
      ),

      // FAB to create new financial year
      floatingActionButton: state.activeYear == null
          ? () {
              final fab = FloatingActionButton.extended(
                onPressed: () => _showCreateYearDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Create Financial Year'),
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
                elevation: AppTheme.elevationLow,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
              );
              if (reduceMotion) return fab;
              return fab
                  .animate()
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .scale(
                    begin: const Offset(0.8, 0.8),
                    end: const Offset(1.0, 1.0),
                    curve: AppTheme.easeOutCurve,
                    duration: AppTheme.normalAnimation,
                  );
            }()
          : null,
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceXxl),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(
              Icons.calendar_today_outlined,
              size: 34,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppTheme.cardPadding),
          Text(
            'No Financial Years Yet',
            style: AppTextStyles.headline(context),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Create a financial year to start tracking your financial performance over time.',
            style: AppTextStyles.body(context).copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spaceXl),
          ElevatedButton.icon(
            onPressed: () => _showCreateYearDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Create Financial Year'),
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceXl,
                vertical: AppTheme.spaceMd,
              ),
              minimumSize: const Size(0, AppTheme.buttonHeight),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildYearsList(
    BuildContext context,
    ThemeData theme,
    FinancialYearsState state,
    bool reduceMotion,
  ) {
    Widget enter(Widget child,
        {int delay = 0,
        double begin = 0.1,
        bool scale = false,
        bool horizontal = false}) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      if (scale) {
        return animated.scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1.0, 1.0),
          curve: AppTheme.easeOutCurve,
          duration: AppTheme.normalAnimation,
        );
      }
      return horizontal
          ? animated.slideX(
              begin: -0.2,
              end: 0,
              duration: AppTheme.normalAnimation,
              curve: AppTheme.easeOutCurve)
          : animated.slideY(begin: begin, end: 0, curve: AppTheme.easeOutCurve);
    }

    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Active Year Section
          if (state.activeYear != null) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.spaceMd,
              children: [
                enter(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceMd,
                      vertical: AppTheme.spaceXs,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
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
                        const SizedBox(width: AppTheme.spaceSm),
                        Text(
                          'ACTIVE',
                          style: AppTextStyles.label(context).copyWith(
                            color: Colors.green,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  scale: true,
                ),
                Text(
                  'Current Financial Year',
                  style: AppTextStyles.sectionTitle(context),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceLg),
            enter(
              FinancialYearCard(
                year: state.activeYear!,
                summary: state.activeYearSummary,
                isActive: true,
                onTap: () => _showYearDetail(context, state.activeYear!),
                onClose: () => _showCloseYearDialog(context, state.activeYear!),
              ),
            ),
            const SizedBox(height: AppTheme.spaceXl),
          ],

          // Closed/Archived Years Section
          if (state.years
              .any((y) => y.status != FinancialYearStatus.active.name)) ...[
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppTheme.spaceSm,
              children: [
                Icon(
                  Icons.archive_outlined,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                Text(
                  'Closed Years',
                  style: AppTextStyles.sectionTitle(context),
                ),
                enter(
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTheme.spaceSm,
                      vertical: AppTheme.spaceXs,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppTheme.radiusXs),
                    ),
                    child: Text(
                      '${state.years.where((y) => y.status != FinancialYearStatus.active.name).length}',
                      style: AppTextStyles.label(context),
                    ),
                  ),
                  scale: true,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceLg),
            ...state.years
                .where((y) => y.status != FinancialYearStatus.active.name)
                .toList()
                .asMap()
                .entries
                .map((entry) {
              final index = entry.key;
              final year = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppTheme.spaceLg),
                child: enter(
                  FinancialYearCard(
                    year: year,
                    summary: state.years
                        .where((s) => s.id == year.id)
                        .map<FinancialYearSummary?>((y) => null)
                        .firstOrNull,
                    onTap: () => _showYearDetail(context, year),
                    onDelete: () => _confirmDeleteYear(context, year),
                  ),
                  delay: index * 80,
                  horizontal: true,
                ),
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
            Icon(Icons.info_outline,
                color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppTheme.spaceMd),
            const Text('About Financial Years'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Financial years help you track and analyze your financial performance over specific periods.',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                'Key Features:',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              const BulletText('Create custom financial year periods'),
              const BulletText(
                  'View monthly breakdowns of income and expenses'),
              const BulletText('Close years to archive and encrypt all data'),
              const BulletText('Compare performance across different years'),
              const BulletText('Export historical financial data'),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                'Security:',
                style: AppTextStyles.body(context)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: AppTheme.spaceSm),
              Text(
                'All closed financial year data is encrypted using AES-256 encryption and stored securely.',
                style: AppTextStyles.body(context),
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
      padding: const EdgeInsets.only(
        left: AppTheme.spaceSm,
        bottom: AppTheme.spaceXs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• ', style: AppTextStyles.body(context)),
          Expanded(
            child: Text(text, style: AppTextStyles.body(context)),
          ),
        ],
      ),
    );
  }
}
