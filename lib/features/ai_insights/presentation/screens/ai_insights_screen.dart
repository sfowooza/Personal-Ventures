import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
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
        icon: const Icon(Icons.analytics, color: Colors.white),
        label: const Text(
          'Ask AI',
          style: TextStyle(color: Colors.white),
        ),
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
                  child: Icon(
                    Icons.analytics,
                    size: 60,
                    color: Colors.white.withOpacity(0.2),
                  )
                      .animate(onPlay: (controller) => controller.repeat(reverse: true))
                      .scale(
                        begin: const Offset(1.0, 1.0),
                        end: const Offset(1.08, 1.08),
                        duration: 2500.ms,
                        curve: Curves.easeInOut,
                      ),
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh, color: Colors.white),
                tooltip: 'Refresh Insights',
                onPressed: () => ref.read(aIInsightsNotifierProvider.notifier).refresh(),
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
            _buildInsightsSliver(context, theme, state, ref),
        ],
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, ThemeData theme, String error, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
          const SizedBox(height: 16),
          Text('Unable to generate insights', style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            error,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () => ref.read(aIInsightsNotifierProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(48),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.lightbulb_outline,
            size: 80,
            color: theme.colorScheme.outline.withOpacity(0.5),
          ),
          const SizedBox(height: 24),
          Text(
            'No Insights Yet',
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Text(
            'Add income and expenses to get personalized financial advice.',
            style: theme.textTheme.bodyMedium?.copyWith(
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
  ) {
    return SliverPadding(
      padding: const EdgeInsets.all(16),
      sliver: SliverList(
        delegate: SliverChildListDelegate([
          // Health Score Card
          if (state.healthScore != null) ...[
            HealthScoreCard(
              score: state.healthScore!,
              incomeStability: state.healthScoreBreakdown['incomeStability'] ?? 0.0,
              savingsRate: state.healthScoreBreakdown['savingsRate'] ?? 0.0,
              debtManagement: state.healthScoreBreakdown['debtManagement'] ?? 0.0,
              budgetDiscipline: state.healthScoreBreakdown['budgetDiscipline'] ?? 0.0,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 16),
          ],

          // Critical Alerts
          if (state.criticalInsights.isNotEmpty) ...[
            _SectionHeader(
              title: 'Critical Alerts',
              count: state.criticalInsights.length,
              icon: Icons.warning,
              color: Colors.red,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 8),
            ...state.criticalInsights.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InsightCard(insight: entry.value)
                  .animate(delay: (entry.key * 80).ms)
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            )),
            const SizedBox(height: 16),
          ],

          // Warnings
          if (state.warningInsights.isNotEmpty) ...[
            _SectionHeader(
              title: 'Warnings',
              count: state.warningInsights.length,
              icon: Icons.report_problem,
              color: Colors.orange,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 8),
            ...state.warningInsights.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InsightCard(insight: entry.value)
                  .animate(delay: (entry.key * 80).ms)
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            )),
            const SizedBox(height: 16),
          ],

          // Suggestions
          if (state.suggestions.isNotEmpty) ...[
            _SectionHeader(
              title: 'Suggestions',
              count: state.suggestions.length,
              icon: Icons.lightbulb,
              color: Colors.blue,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 8),
            ...state.suggestions.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InsightCard(insight: entry.value)
                  .animate(delay: (entry.key * 80).ms)
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            )),
            const SizedBox(height: 16),
          ],

          // Positive News
          if (state.positiveInsights.isNotEmpty) ...[
            _SectionHeader(
              title: 'Good News',
              count: state.positiveInsights.length,
              icon: Icons.check_circle,
              color: Colors.green,
            )
                .animate()
                .fadeIn(duration: AppTheme.normalAnimation)
                .slideX(begin: -0.1, end: 0, curve: AppTheme.easeOutCurve),
            const SizedBox(height: 8),
            ...state.positiveInsights.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InsightCard(insight: entry.value)
                  .animate(delay: (entry.key * 80).ms)
                  .fadeIn(duration: AppTheme.normalAnimation)
                  .slideY(begin: 0.1, end: 0, curve: AppTheme.easeOutCurve),
            )),
            const SizedBox(height: 16),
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
            const SizedBox(width: 12),
            const Expanded(child: Text('About Financial Health')),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'The Financial Health Analyzer analyzes your data to provide personalized recommendations:',
                style: TextStyle(fontSize: 14),
              ),
              SizedBox(height: 16),
              _BulletItem('Cash flow analysis and savings rate'),
              _BulletItem('Spending pattern detection'),
              _BulletItem('Investment performance tracking'),
              _BulletItem('Debt management advice'),
              _BulletItem('Budget utilization alerts'),
              _BulletItem('Financial health scoring'),
              SizedBox(height: 16),
              Text(
                'Insights are generated based on your recorded transactions.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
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
    final theme = Theme.of(context);

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 4),
        Text(
          title,
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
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
      padding: const EdgeInsets.only(left: 8, bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('• ', style: TextStyle(fontSize: 14)),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}
