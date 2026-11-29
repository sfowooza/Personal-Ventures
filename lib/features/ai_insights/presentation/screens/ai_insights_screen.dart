import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:personal_ventures/core/constants/text_styles.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import '../../../../core/theme/page_routes.dart';
import '../providers/ai_insights_provider.dart';
import 'widgets/insight_card.dart';
import 'widgets/health_score_card.dart';
import 'ai_chat_screen.dart';

/// AI Insights Screen - Financial Health Analyzer
/// Displays AI-powered financial advice and recommendations
class AIInsightsScreen extends ConsumerWidget {
  const AIInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(aIInsightsNotifierProvider);
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          NavigatorExtension.pushSlideUp(
            context,
            const AIChatScreen(),
          );
        },
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        elevation: AppTheme.elevationLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        ),
        icon: const Icon(Icons.analytics),
        label: const Text('Ask AI'),
      ),
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: theme.colorScheme.primary,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 16, bottom: 16),
              title: const Text(
                'Financial Health',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 17,
                ),
              ),
              background: DecoratedBox(
                position: DecorationPosition.foreground,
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
                  child: () {
                    final watermark = Icon(
                      Icons.analytics,
                      size: 60,
                      color: Colors.white.withOpacity(0.2),
                    );
                    if (reduceMotion) return watermark;
                    return watermark
                        .animate(
                            onPlay: (controller) =>
                                controller.repeat(reverse: true))
                        .scale(
                          begin: const Offset(1.0, 1.0),
                          end: const Offset(1.08, 1.08),
                          duration: 2500.ms,
                          curve: Curves.easeInOut,
                        );
                  }(),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Refresh Insights',
                onPressed: () =>
                    ref.read(aIInsightsNotifierProvider.notifier).refresh(),
              ),
              IconButton(
                icon: const Icon(Icons.info_outline, color: Colors.white),
                tooltip: 'About',
                onPressed: () => _showInfoDialog(context),
              ),
            ],
          ),

          // Content
          if (state.isLoading)
            const SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Analyzing your finances...'),
                  ],
                ),
              ),
            )
          else if (state.isError)
            SliverFillRemaining(
              child: _buildErrorState(context, theme, state.errorMessage!, ref),
            )
          else if (state.insights.isEmpty)
            SliverFillRemaining(
              child: _buildEmptyState(context, theme),
            )
          else
            _buildInsightsSliver(context, theme, state, ref, reduceMotion),
        ],
      ),
    );
  }

  Widget _buildErrorState(
      BuildContext context, ThemeData theme, String error, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: theme.colorScheme.errorContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(
              Icons.error_outline,
              size: 34,
              color: theme.colorScheme.error,
            ),
          ),
          const SizedBox(height: AppTheme.spaceXl),
          Text('Unable to generate insights',
              style: AppTextStyles.headline(context)),
          const SizedBox(height: AppTheme.spaceSm),
          Text(
            error,
            style: AppTextStyles.body(context)
                .copyWith(color: theme.colorScheme.error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.cardPadding),
          ElevatedButton.icon(
            onPressed: () =>
                ref.read(aIInsightsNotifierProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(AppTheme.spaceXxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            ),
            child: Icon(
              Icons.lightbulb_outline,
              size: 34,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: AppTheme.cardPadding),
          Text(
            'No Insights Yet',
            style: AppTextStyles.headline(context),
          ),
          const SizedBox(height: AppTheme.spaceMd),
          Text(
            'Add income and expenses to get personalized financial advice.',
            style: AppTextStyles.body(context).copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInsightsSliver(
    BuildContext context,
    ThemeData theme,
    AIInsightsState state,
    WidgetRef ref,
    bool reduceMotion,
  ) {
    Widget enter(
      Widget child, {
      int delay = 0,
      double begin = 0.1,
      bool horizontal = false,
    }) {
      if (reduceMotion) return child;
      final animated = child
          .animate(delay: Duration(milliseconds: delay))
          .fadeIn(duration: AppTheme.normalAnimation);
      return horizontal
          ? animated.slideX(begin: begin, end: 0, curve: AppTheme.easeOutCurve)
          : animated.slideY(begin: begin, end: 0, curve: AppTheme.easeOutCurve);
    }

    return SliverPadding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Health Score Card
          if (state.healthScore != null) ...[
            enter(
              HealthScoreCard(
                score: state.healthScore!,
                incomeStability:
                    state.healthScoreBreakdown['incomeStability'] ?? 0.0,
                savingsRate: state.healthScoreBreakdown['savingsRate'] ?? 0.0,
                debtManagement:
                    state.healthScoreBreakdown['debtManagement'] ?? 0.0,
                budgetDiscipline:
                    state.healthScoreBreakdown['budgetDiscipline'] ?? 0.0,
              ),
            ),
            const SizedBox(height: AppTheme.spaceLg),
          ],

          // Critical Alerts
          if (state.criticalInsights.isNotEmpty) ...[
            enter(
              _SectionHeader(
                title: 'Critical Alerts',
                count: state.criticalInsights.length,
                icon: Icons.warning,
                color: Colors.red,
              ),
              horizontal: true,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            ...state.criticalInsights.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  child: enter(
                    InsightCard(insight: entry.value),
                    delay: entry.key * 80,
                  ),
                )),
            const SizedBox(height: AppTheme.spaceLg),
          ],

          // Warnings
          if (state.warningInsights.isNotEmpty) ...[
            enter(
              _SectionHeader(
                title: 'Warnings',
                count: state.warningInsights.length,
                icon: Icons.report_problem,
                color: Colors.orange,
              ),
              horizontal: true,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            ...state.warningInsights.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  child: enter(
                    InsightCard(insight: entry.value),
                    delay: entry.key * 80,
                  ),
                )),
            const SizedBox(height: AppTheme.spaceLg),
          ],

          // Suggestions
          if (state.suggestions.isNotEmpty) ...[
            enter(
              _SectionHeader(
                title: 'Suggestions',
                count: state.suggestions.length,
                icon: Icons.lightbulb,
                color: Colors.blue,
              ),
              horizontal: true,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            ...state.suggestions.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  child: enter(
                    InsightCard(insight: entry.value),
                    delay: entry.key * 80,
                  ),
                )),
            const SizedBox(height: AppTheme.spaceLg),
          ],

          // Positive News
          if (state.positiveInsights.isNotEmpty) ...[
            enter(
              _SectionHeader(
                title: 'Good News',
                count: state.positiveInsights.length,
                icon: Icons.check_circle,
                color: Colors.green,
              ),
              horizontal: true,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            ...state.positiveInsights.asMap().entries.map((entry) => Padding(
                  padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
                  child: enter(
                    InsightCard(insight: entry.value),
                    delay: entry.key * 80,
                  ),
                )),
            const SizedBox(height: AppTheme.spaceLg),
          ],
        ]),
      ),
    );
  }

  void _showInfoDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.analytics, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: AppTheme.spaceMd),
            const Expanded(child: Text('About Financial Health')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'The Financial Health Analyzer analyzes your data to provide personalized recommendations:',
                style: AppTextStyles.body(context),
              ),
              const SizedBox(height: AppTheme.spaceMd),
              const _BulletItem('Cash flow analysis and savings rate'),
              const _BulletItem('Spending pattern detection'),
              const _BulletItem('Investment performance tracking'),
              const _BulletItem('Debt management advice'),
              const _BulletItem('Budget utilization alerts'),
              const _BulletItem('Financial health scoring'),
              const SizedBox(height: AppTheme.spaceMd),
              Text(
                'Insights are generated based on your recorded transactions.',
                style: AppTextStyles.label(context),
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

class _SectionHeader extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppTheme.spaceSm,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceSm,
            vertical: AppTheme.spaceXs,
          ),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppTheme.radiusXs),
          ),
          child: Text(
            '$count',
            style: AppTextStyles.label(context).copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Icon(icon, color: color, size: 18),
        Text(
          title,
          style: AppTextStyles.sectionTitle(context),
        ),
      ],
    );
  }
}

class _BulletItem extends StatelessWidget {
  final String text;

  const _BulletItem(this.text);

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
          Expanded(child: Text(text, style: AppTextStyles.body(context))),
        ],
      ),
    );
  }
}
