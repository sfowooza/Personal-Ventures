import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/widgets/styled_form_field.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/constants/enums.dart';
import '../../../../core/constants/text_styles.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/animations/animation_utils.dart';
import '../providers/investments_provider.dart';

class InvestmentsScreen extends ConsumerStatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  ConsumerState<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends ConsumerState<InvestmentsScreen>
    with TickerProviderStateMixin {
  late AnimationController _fabController;
  late AnimationController _headerController;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: 400.ms,
    );
    _headerController = AnimationController(
      vsync: this,
      duration: 600.ms,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(investmentsNotifierProvider.notifier).refresh();
      _fabController.forward();
      _headerController.forward();
    });
  }

  @override
  void dispose() {
    _fabController.dispose();
    _headerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final investmentsState = ref.watch(investmentsNotifierProvider);
    final reduceMotion = useReducedMotion(context);

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // Modern App Bar with Glass Effect
          SliverAppBar(
            expandedHeight: 280,
            floating: false,
            pinned: true,
            backgroundColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 16),
              title: Text(
                'Investments',
                style: AppTextStyles.headline(context).copyWith(
                  color: AppColors.white,
                  shadows: [
                    Shadow(
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                      color: AppColors.black.withOpacity(0.3),
                    ),
                  ],
                ),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  // Animated Gradient Background
                  () {
                    final header = Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.investmentColor,
                            AppColors.investmentColor.withOpacity(0.7),
                            AppColors.primaryBlueDark,
                          ],
                        ),
                      ),
                    );
                    if (reduceMotion) return header;
                    return header
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(
                          duration: 3000.ms,
                          color: AppColors.white.withOpacity(0.3),
                          angle: 45,
                        );
                  }(),

                  // Decorative circles
                  Positioned(
                    top: -50,
                    right: -50,
                    child: Container(
                      width: 200,
                      height: 200,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withOpacity(0.1),
                      ),
                    )
                        .animate()
                        .scale(duration: 800.ms, curve: Curves.elasticOut),
                  ),
                  Positioned(
                    bottom: 50,
                    left: -30,
                    child: Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white.withOpacity(0.1),
                      ),
                    ).animate().scale(
                        delay: 200.ms,
                        duration: 800.ms,
                        curve: Curves.elasticOut),
                  ),

                  // Total Value Display
                  Positioned(
                    top: 80,
                    left: 0,
                    right: 0,
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: AppTheme.spaceLg,
                              vertical: AppTheme.spaceSm),
                          decoration: BoxDecoration(
                            color: AppColors.white.withOpacity(0.2),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                            border: Border.all(
                              color: AppColors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Total Value',
                            style: AppTextStyles.body(context).copyWith(
                              color: AppColors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.3),
                        const SizedBox(height: AppTheme.spaceLg),
                        if (investmentsState.isLoading)
                          const SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              color: AppColors.white,
                              strokeWidth: 3,
                            ),
                          )
                        else
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                CurrencyFormatter.format(
                                    investmentsState.totalValue),
                                style: AppTextStyles.display(context).copyWith(
                                  color: investmentsState.totalProfit >= 0
                                      ? AppColors.white
                                      : AppColors.primaryRedLight,
                                  fontSize: 42,
                                  shadows: [
                                    Shadow(
                                      offset: const Offset(0, 4),
                                      blurRadius: 8,
                                      color: investmentsState.totalProfit >= 0
                                          ? const Color(0x40000000)
                                          : const Color(0x40FF0000),
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(delay: 300.ms).scale(),
                            ],
                          ),
                        if (!investmentsState.isLoading &&
                            investmentsState.investments.isNotEmpty)
                          Padding(
                            padding:
                                const EdgeInsets.only(top: AppTheme.spaceMd),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  investmentsState.totalProfit >= 0
                                      ? Icons.trending_up
                                      : Icons.trending_down,
                                  color: AppColors.white.withOpacity(0.9),
                                  size: 20,
                                ),
                                const SizedBox(width: AppTheme.spaceSm),
                                Text(
                                  '${investmentsState.totalProfit >= 0 ? '+' : ''}${CurrencyFormatter.format(investmentsState.totalProfit)}',
                                  style: AppTextStyles.body(context).copyWith(
                                    color: AppColors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                                const SizedBox(width: AppTheme.spaceXs),
                                Text(
                                  '(${investmentsState.profitPercentage.toStringAsFixed(1)}%)',
                                  style: AppTextStyles.body(context).copyWith(
                                    color: AppColors.white.withOpacity(0.7),
                                  ),
                                ),
                              ],
                            ).animate().fadeIn(delay: 400.ms),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Content
          if (investmentsState.isLoading)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: AppColors.investmentColor,
                    )
                        .animate()
                        .scale(duration: 1000.ms, curve: Curves.easeInOut)
                        .then()
                        .shimmer(duration: 1500.ms),
                    const SizedBox(height: AppTheme.spaceXl),
                    Text(
                      'Loading your investments...',
                      style: theme.textTheme.bodyLarge,
                    ).animate().fadeIn(delay: 300.ms),
                  ],
                ),
              ),
            )
          else if (investmentsState.error != null)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 64,
                      color: theme.colorScheme.error,
                    ).animate().shake(),
                    const SizedBox(height: AppTheme.spaceLg),
                    Text(
                      'Error: ${investmentsState.error}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ).animate().fadeIn(),
                  ],
                ),
              ),
            )
          else if (investmentsState.investments.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [
                            AppColors.investmentColor.withOpacity(0.2),
                            AppColors.investmentColor.withOpacity(0.1),
                          ],
                        ),
                      ),
                      child: Icon(
                        Icons.show_chart_outlined,
                        size: 64,
                        color: AppColors.investmentColor,
                      ),
                    )
                        .animate()
                        .scale(duration: 600.ms, curve: Curves.elasticOut)
                        .then()
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(
                            duration: 2000.ms,
                            color: AppColors.white.withOpacity(0.3)),
                    const SizedBox(height: AppTheme.spaceXl),
                    Text(
                      'No investments yet',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: AppTheme.spaceMd),
                    Text(
                      'Start building your investment portfolio',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ).animate().fadeIn(delay: 300.ms),
                    const SizedBox(height: AppTheme.spaceXxl),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.investmentColor,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        boxShadow: AppTheme.shadowSubtle,
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => _showAddInvestmentDialog(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Your First Investment'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: AppColors.white,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 32,
                            vertical: 16,
                          ),
                        ),
                      ),
                    ).animate().fadeIn(delay: 400.ms).scale(),
                  ],
                ),
              ),
            )
          else
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Investment Streams Tabs with Animated Chips
                    _buildStreamTabs(theme, investmentsState),

                    const SizedBox(height: AppTheme.spaceXxl),

                    // Investment List Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Your Investments',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ).animate().fadeIn().slideX(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.investmentColor.withOpacity(0.1),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: Text(
                            '${investmentsState.investments.length} Total',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.investmentColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ).animate().fadeIn(delay: 100.ms).scale(),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spaceLg),

                    // Investment Cards
                    ...investmentsState.investments
                        .asMap()
                        .entries
                        .map((entry) {
                      final index = entry.key;
                      final investment = entry.value;
                      return _buildInvestmentCard(
                        context,
                        theme,
                        investment,
                        index,
                      );
                    }),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
        ],
      ),
      floatingActionButton: AnimatedBuilder(
        animation: _fabController,
        builder: (context, child) {
          return Transform.scale(
            scale: _fabController.value,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.investmentColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: AppTheme.shadowSubtle,
              ),
              child: FloatingActionButton.extended(
                onPressed: () => _showAddInvestmentDialog(context),
                backgroundColor: Colors.transparent,
                elevation: 0,
                icon: const Icon(Icons.add),
                label: const Text('Add Investment'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStreamTabs(ThemeData theme, InvestmentsState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Investment Streams',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ).animate().fadeIn(),
        const SizedBox(height: AppTheme.spaceMd),

        // Animated Stream chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: InvestmentType.values.map((type) {
            final value = state.valueByType[type] ?? 0;
            if (value == 0) return const SizedBox.shrink();
            final index = InvestmentType.values.toList().indexOf(type);

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _getTypeColor(type).withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                border: Border.all(
                  color: _getTypeColor(type).withOpacity(0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: _getTypeColor(type).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _getTypeIcon(type),
                      size: 12,
                      color: _getTypeColor(type),
                    ),
                  )
                      .animate()
                      .scale(
                          delay: (index * 50).ms,
                          duration: 400.ms,
                          curve: Curves.elasticOut)
                      .then()
                      .shimmer(
                        duration: 2000.ms,
                        color: _getTypeColor(type).withOpacity(0.3),
                      ),
                  const SizedBox(width: AppTheme.spaceSm),
                  Text(
                    type.displayName,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceXs),
                  Text(
                    '• ${CurrencyFormatter.formatCompact(value)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: _getTypeColor(type),
                    ),
                  ),
                ],
              ),
            )
                .animate()
                .fadeIn(delay: (index * 50 + 100).ms)
                .slideX(begin: -0.2);
          }).toList(),
        ),
      ],
    ).animate().fadeIn().slideY(begin: -0.2);
  }

  Widget _buildInvestmentCard(
    BuildContext context,
    ThemeData theme,
    dynamic investment,
    int index,
  ) {
    final type = InvestmentType.values.firstWhere(
      (e) => e.name == investment.type,
      orElse: () => InvestmentType.other,
    );

    final profit = investment.currentValue - investment.initialInvestment;
    final profitPercentage = investment.initialInvestment > 0
        ? (profit / investment.initialInvestment * 100)
        : 0.0;
    final typeColor = _getTypeColor(type);

    final hero = Hero(
      tag: 'investment_${investment.id}',
      child: GestureDetector(
        onTap: () =>
            _showInvestmentDetails(context, investment, type, typeColor),
        child: Container(
          margin: const EdgeInsets.only(bottom: AppTheme.spaceLg),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            border: Border.all(
              color: typeColor.withOpacity(0.3),
              width: 1,
            ),
            boxShadow: AppTheme.shadowSubtle,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
            child: Banner(
              location: BannerLocation.topStart,
              message:
                  '${profit >= 0 ? '+' : ''}${profitPercentage.toStringAsFixed(1)}%',
              color:
                  profit >= 0 ? AppColors.secondaryGreen : AppColors.primaryRed,
              child: Container(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header Row
                    Row(
                      children: [
                        // Icon with Glow Effect
                        () {
                          final tile = Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: typeColor.withOpacity(0.1),
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMd),
                            ),
                            child: Icon(
                              _getTypeIcon(type),
                              color: typeColor,
                              size: 28,
                            ),
                          );
                          if (useReducedMotion(context)) return tile;
                          return tile
                              .animate()
                              .scale(
                                  delay: (index * 100).ms,
                                  duration: 400.ms,
                                  curve: Curves.elasticOut)
                              .then()
                              .shimmer(
                                duration: 2000.ms,
                                color: typeColor.withOpacity(0.3),
                              );
                        }(),
                        const SizedBox(width: AppTheme.spaceLg),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                investment.name,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 100).ms),
                              Text(
                                type.displayName,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 150).ms),
                              if (investment.institution != null)
                                Text(
                                  investment.institution!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                                    .animate()
                                    .fadeIn(delay: (index * 100 + 200).ms),
                            ],
                          ),
                        ),
                        // Value
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyFormatter.format(investment.currentValue),
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.investmentColor,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                                .animate()
                                .fadeIn(delay: (index * 100 + 250).ms)
                                .scale(),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  profit >= 0
                                      ? Icons.arrow_upward
                                      : Icons.arrow_downward,
                                  size: 14,
                                  color: profit >= 0
                                      ? AppColors.primaryGreen
                                      : AppColors.expenseColor,
                                )
                                    .animate()
                                    .fadeIn(delay: (index * 100 + 300).ms),
                                const SizedBox(width: 2),
                                Text(
                                  '${profit >= 0 ? '+' : ''}${profitPercentage.toStringAsFixed(1)}%',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: profit >= 0
                                        ? AppColors.primaryGreen
                                        : AppColors.expenseColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                                    .animate()
                                    .fadeIn(delay: (index * 100 + 320).ms),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Progress Bar
                    if (investment.expectedReturn != null &&
                        investment.expectedReturn > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Progress to Expected',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 350).ms),
                              Text(
                                '${((investment.currentValue / investment.expectedReturn * 100).clamp(0, 100)).toStringAsFixed(0)}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: typeColor,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 370).ms),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: (investment.currentValue /
                                      investment.expectedReturn)
                                  .clamp(0, 1),
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(typeColor),
                              minHeight: 10,
                            )
                                .animate()
                                .fadeIn(delay: (index * 100 + 400).ms)
                                .then()
                                .animate(
                                    onPlay: (controller) => controller.repeat())
                                .shimmer(
                                  duration: 2000.ms,
                                  color: AppColors.white.withOpacity(0.5),
                                ),
                          ),
                        ],
                      ),

                    const SizedBox(height: 20),

                    // Details
                    Row(
                      children: [
                        Expanded(
                          child: _buildDetailItem(
                            theme,
                            'Invested',
                            CurrencyFormatter.formatCompact(
                                investment.initialInvestment),
                            index,
                            500,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: _buildDetailItem(
                            theme,
                            'Expected',
                            investment.expectedReturn != null
                                ? CurrencyFormatter.formatCompact(
                                    investment.expectedReturn)
                                : 'N/A',
                            index,
                            550,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          color: theme.colorScheme.outlineVariant,
                        ),
                        Expanded(
                          child: _buildDetailItem(
                            theme,
                            'Risk',
                            investment.riskLevel,
                            index,
                            600,
                          ),
                        ),
                      ],
                    ),

                    if (investment.maturityDate != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppTheme.spaceMd),
                        child: Row(
                          children: [
                            Icon(Icons.event,
                                    size: 16,
                                    color: theme.colorScheme.onSurfaceVariant)
                                .animate()
                                .fadeIn(delay: (index * 100 + 650).ms),
                            const SizedBox(width: AppTheme.spaceXs),
                            Text(
                              'Matures: ${investment.maturityDate.year}-${investment.maturityDate.month.toString().padLeft(2, '0')}-${investment.maturityDate.day.toString().padLeft(2, '0')}',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ).animate().fadeIn(delay: (index * 100 + 670).ms),
                          ],
                        ),
                      ),

                    const SizedBox(height: 20),

                    // Action Buttons — Wrap keeps narrow screens overflow-free.
                    Wrap(
                      spacing: AppTheme.spaceMd,
                      runSpacing: AppTheme.spaceSm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 108),
                          child: _ActionButton(
                            icon: Icons.add_circle_outline,
                            label: 'Contribute',
                            color: typeColor,
                            onTap: () =>
                                _showContributionDialog(context, investment),
                            index: index,
                            delay: 700,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 88),
                          child: _ActionButton(
                            icon: Icons.update,
                            label: 'Update',
                            color: AppColors.investmentColor,
                            onTap: () =>
                                _showUpdateValueDialog(context, investment),
                            index: index,
                            delay: 750,
                          ),
                        ),
                        _ActionButton(
                          icon: Icons.edit_outlined,
                          label: '',
                          color: theme.colorScheme.onSurfaceVariant,
                          onTap: () =>
                              _showEditInvestmentDialog(context, investment),
                          index: index,
                          delay: 800,
                          isSmall: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (useReducedMotion(context)) return hero;
    return hero
        .animate()
        .fadeIn(delay: (index * 80).ms)
        .slideY(begin: 0.1)
        .then()
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .shimmer(duration: 3000.ms, color: typeColor.withOpacity(0.1));
  }

  Widget _buildDetailItem(
    ThemeData theme,
    String label,
    String value,
    int cardIndex,
    int delay,
  ) {
    return Column(
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ).animate().fadeIn(delay: (cardIndex * 100 + delay).ms),
        const SizedBox(height: 2),
        Text(
          value,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ).animate().fadeIn(delay: (cardIndex * 100 + delay + 30).ms).scale(),
      ],
    );
  }

  IconData _getTypeIcon(InvestmentType type) {
    switch (type) {
      case InvestmentType.realEstate:
      case InvestmentType.rentalProperty:
        return Icons.home;
      case InvestmentType.agriculture:
      case InvestmentType.farming:
        return Icons.agriculture;
      case InvestmentType.stocks:
        return Icons.show_chart;
      case InvestmentType.bonds:
        return Icons.description;
      case InvestmentType.mutualFunds:
        return Icons.pie_chart;
      case InvestmentType.cryptocurrency:
        return Icons.currency_bitcoin;
      case InvestmentType.business:
        return Icons.business;
      case InvestmentType.commodities:
        return Icons.inventory_2;
      case InvestmentType.fixedDeposit:
        return Icons.lock_clock;
      case InvestmentType.nssf:
        return Icons.account_balance;
      case InvestmentType.reit:
        return Icons.apartment;
      case InvestmentType.livestock:
        return Icons.pets;
      case InvestmentType.other:
        return Icons.help_outline;
    }
  }

  Color _getTypeColor(InvestmentType type) {
    switch (type) {
      case InvestmentType.realEstate:
      case InvestmentType.rentalProperty:
        return AppColors.taxesColor;
      case InvestmentType.agriculture:
      case InvestmentType.farming:
        return AppColors.secondaryGreen;
      case InvestmentType.stocks:
        return AppColors.primaryBlue;
      case InvestmentType.bonds:
        return AppColors.primaryPurple;
      case InvestmentType.mutualFunds:
        return AppColors.primaryOrange;
      case InvestmentType.cryptocurrency:
        return AppColors.primaryPurpleDark;
      case InvestmentType.business:
        return AppColors.utilitiesColor;
      case InvestmentType.commodities:
        return AppColors.foodColor;
      case InvestmentType.fixedDeposit:
        return AppColors.shoppingColor;
      case InvestmentType.nssf:
        return AppColors.primaryBlueDark;
      case InvestmentType.reit:
        return AppColors.taxesColor;
      case InvestmentType.livestock:
        return AppColors.charityColor;
      case InvestmentType.other:
        return AppColors.grey600;
    }
  }

  void _showInvestmentDetails(
    BuildContext context,
    dynamic investment,
    InvestmentType type,
    Color typeColor,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _InvestmentDetailsSheet(
        investment: investment,
        type: type,
        typeColor: typeColor,
      ),
    );
  }

  void _showAddInvestmentDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddInvestmentDialog(),
    );
  }

  void _showEditInvestmentDialog(BuildContext context, dynamic investment) {
    showDialog(
      context: context,
      builder: (context) => AddInvestmentDialog(investment: investment),
    );
  }

  void _showUpdateValueDialog(BuildContext context, dynamic investment) {
    showDialog(
      context: context,
      builder: (context) => UpdateValueDialog(investment: investment),
    );
  }

  void _showContributionDialog(BuildContext context, dynamic investment) {
    showDialog(
      context: context,
      builder: (context) => ContributionDialog(investment: investment),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  final int index;
  final int delay;
  final bool isSmall;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    required this.index,
    required this.delay,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (isSmall) {
      return Container(
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        ),
        child: IconButton(
          onPressed: onTap,
          icon: Icon(icon, size: 20),
          color: color,
        ),
      ).animate().fadeIn(delay: (index * 80 + delay).ms).scale();
    }

    return Container(
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
        border: Border.all(
          color: color.withOpacity(0.3),
        ),
      ),
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: Colors.transparent,
          side: BorderSide.none,
          padding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    ).animate().fadeIn(delay: (index * 80 + delay).ms).slideX(begin: -0.2);
  }
}

// Investment Details Bottom Sheet
class _InvestmentDetailsSheet extends StatelessWidget {
  final dynamic investment;
  final InvestmentType type;
  final Color typeColor;

  const _InvestmentDetailsSheet({
    required this.investment,
    required this.type,
    required this.typeColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profit = investment.currentValue - investment.initialInvestment;
    final profitPercentage = investment.initialInvestment > 0
        ? (profit / investment.initialInvestment * 100)
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLg)),
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ).animate().scale(),

              const SizedBox(height: AppTheme.spaceXl),

              // Header
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: typeColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                    ),
                    child: Icon(
                      _getTypeIcon(type),
                      color: typeColor,
                      size: 32,
                    ),
                  ).animate().scale(),
                  const SizedBox(width: AppTheme.spaceLg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          investment.name,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ).animate().fadeIn(delay: 100.ms),
                        if (investment.institution != null)
                          Text(
                            investment.institution!,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ).animate().fadeIn(delay: 150.ms),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppTheme.spaceXl),

              // Value Card
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: AppColors.investmentColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
                ),
                child: Column(
                  children: [
                    Text(
                      'Current Value',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.white.withOpacity(0.9),
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: AppTheme.spaceSm),
                    Text(
                      CurrencyFormatter.format(investment.currentValue),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate().fadeIn(delay: 250.ms).scale(),
                    const SizedBox(height: AppTheme.spaceLg),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Invested: ${CurrencyFormatter.format(investment.initialInvestment)}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.white.withOpacity(0.9),
                          ),
                        ).animate().fadeIn(delay: 300.ms),
                        Row(
                          children: [
                            Icon(
                              profit >= 0
                                  ? Icons.trending_up
                                  : Icons.trending_down,
                              color: AppColors.white,
                              size: 16,
                            ),
                            const SizedBox(width: AppTheme.spaceXs),
                            Text(
                              '${profit >= 0 ? '+' : ''}${profitPercentage.toStringAsFixed(1)}%',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ).animate().fadeIn(delay: 320.ms),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(),

              const SizedBox(height: AppTheme.spaceXl),

              // Details
              if (investment.accountNumber != null ||
                  investment.expectedReturn != null ||
                  investment.interestRate != null ||
                  investment.maturityDate != null ||
                  investment.notes != null) ...[
                Text(
                  'Details',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(delay: 350.ms),
                const SizedBox(height: AppTheme.spaceMd),
                if (investment.accountNumber != null)
                  _DetailRow(
                    icon: Icons.account_balance,
                    label: 'Account Number',
                    value: investment.accountNumber!,
                    delay: 400,
                  ),
                if (investment.expectedReturn != null)
                  _DetailRow(
                    icon: Icons.flag,
                    label: 'Expected Return',
                    value: CurrencyFormatter.format(investment.expectedReturn),
                    delay: 450,
                  ),
                if (investment.interestRate != null)
                  _DetailRow(
                    icon: Icons.percent,
                    label: 'Interest Rate',
                    value: '${investment.interestRate}%',
                    delay: 500,
                  ),
                if (investment.maturityDate != null)
                  _DetailRow(
                    icon: Icons.calendar_today,
                    label: 'Maturity Date',
                    value:
                        '${investment.maturityDate.year}-${investment.maturityDate.month.toString().padLeft(2, '0')}-${investment.maturityDate.day.toString().padLeft(2, '0')}',
                    delay: 550,
                  ),
                if (investment.notes != null)
                  _DetailRow(
                    icon: Icons.note,
                    label: 'Notes',
                    value: investment.notes!,
                    delay: 600,
                  ),
                const SizedBox(height: AppTheme.spaceXl),
              ],

              // Actions
              Row(
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          minHeight: AppTheme.buttonHeight),
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          // Show edit dialog
                        },
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                    ),
                  ).animate().fadeIn(delay: 650.ms).slideX(begin: -0.2),
                  const SizedBox(width: AppTheme.spaceLg),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                          minHeight: AppTheme.buttonHeight),
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          // Show delete confirmation
                        },
                        icon: const Icon(Icons.delete),
                        label: const Text('Delete'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryRed,
                        ),
                      ),
                    ),
                  ).animate().fadeIn(delay: 700.ms).slideX(begin: 0.2),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn().slideY(begin: 0.3);
  }

  IconData _getTypeIcon(InvestmentType type) {
    switch (type) {
      case InvestmentType.realEstate:
      case InvestmentType.rentalProperty:
        return Icons.home;
      case InvestmentType.agriculture:
      case InvestmentType.farming:
        return Icons.agriculture;
      case InvestmentType.stocks:
        return Icons.show_chart;
      case InvestmentType.bonds:
        return Icons.description;
      case InvestmentType.mutualFunds:
        return Icons.pie_chart;
      case InvestmentType.cryptocurrency:
        return Icons.currency_bitcoin;
      case InvestmentType.business:
        return Icons.business;
      case InvestmentType.commodities:
        return Icons.inventory_2;
      case InvestmentType.fixedDeposit:
        return Icons.lock_clock;
      case InvestmentType.nssf:
        return Icons.account_balance;
      case InvestmentType.reit:
        return Icons.apartment;
      case InvestmentType.livestock:
        return Icons.pets;
      case InvestmentType.other:
        return Icons.help_outline;
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final int delay;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTheme.spaceMd),
      child: Row(
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant)
              .animate()
              .fadeIn(delay: delay.ms),
          const SizedBox(width: AppTheme.spaceMd),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ).animate().fadeIn(delay: (delay + 50).ms),
          const Spacer(),
          Text(
            value,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ).animate().fadeIn(delay: (delay + 100).ms),
        ],
      ),
    );
  }
}

// Add/Edit Investment Dialog
class AddInvestmentDialog extends ConsumerStatefulWidget {
  final dynamic investment;

  const AddInvestmentDialog({super.key, this.investment});

  @override
  ConsumerState<AddInvestmentDialog> createState() =>
      _AddInvestmentDialogState();
}

class _AddInvestmentDialogState extends ConsumerState<AddInvestmentDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _dialogController;
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _institutionController = TextEditingController();
  final _initialInvestmentController = TextEditingController();
  final _expectedReturnController = TextEditingController();
  final _interestRateController = TextEditingController();
  final _notesController = TextEditingController();
  final List<double> _quickAmounts = [1000, 5000, 10000, 50000];

  InvestmentType _selectedType = InvestmentType.other;
  RiskLevel _selectedRisk = RiskLevel.medium;
  DateTime? _maturityDate;

  @override
  void initState() {
    super.initState();
    _dialogController = AnimationController(
      vsync: this,
      duration: 300.ms,
    );
    _dialogController.forward();
    if (widget.investment != null) {
      _nameController.text = widget.investment.name;
      _accountNumberController.text = widget.investment.accountNumber ?? '';
      _institutionController.text = widget.investment.institution ?? '';
      _initialInvestmentController.text =
          widget.investment.initialInvestment.toString();
      _expectedReturnController.text =
          widget.investment.expectedReturn?.toString() ?? '';
      _interestRateController.text =
          widget.investment.interestRate?.toString() ?? '';
      _notesController.text = widget.investment.notes ?? '';
      _selectedType = InvestmentType.values.firstWhere(
        (e) => e.name == widget.investment.type,
        orElse: () => InvestmentType.other,
      );
      _selectedRisk = RiskLevel.values.firstWhere(
        (e) => e.name == widget.investment.riskLevel,
        orElse: () => RiskLevel.medium,
      );
      _maturityDate = widget.investment.maturityDate;
    }
  }

  @override
  void dispose() {
    _dialogController.dispose();
    _nameController.dispose();
    _accountNumberController.dispose();
    _institutionController.dispose();
    _initialInvestmentController.dispose();
    _expectedReturnController.dispose();
    _interestRateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScaleTransition(
      scale: CurvedAnimation(
        parent: _dialogController,
        curve: Curves.easeOutBack,
      ),
      child: Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.9,
          constraints: const BoxConstraints(maxHeight: 700),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                theme.colorScheme.surface,
                theme.colorScheme.surfaceContainerHighest.withOpacity(0.3),
              ],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusXl),
          ),
          padding: const EdgeInsets.all(AppTheme.spaceXl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.investmentColor,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: const Icon(
                          Icons.show_chart,
                          color: AppColors.white,
                        ),
                      ).animate().scale(),
                      const SizedBox(width: AppTheme.spaceLg),
                      Text(
                        widget.investment == null
                            ? 'Add Investment'
                            : 'Edit Investment',
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ).animate().fadeIn(delay: 100.ms),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ).animate().fadeIn(delay: 150.ms).scale(),
                ],
              ),
              const SizedBox(height: AppTheme.spaceXl),

              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _buildAnimatedTextField(
                        _nameController,
                        'Investment Name',
                        Icons.label,
                        200,
                        hintText: 'e.g., My Farm, Rental Property A',
                        helperText: 'This name groups your investments',
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Type Selector with Chips
                      Text(
                        'Investment Type',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ).animate().fadeIn(delay: 250.ms),
                      const SizedBox(height: AppTheme.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: InvestmentType.values.map((type) {
                          final isSelected = _selectedType == type;
                          return InkWell(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                            onTap: () => setState(() => _selectedType = type),
                            child: AnimatedContainer(
                              duration: 200.ms,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? LinearGradient(
                                        colors: [
                                          AppColors.investmentColor,
                                          AppColors.investmentColor
                                              .withOpacity(0.8),
                                        ],
                                      )
                                    : null,
                                color: isSelected
                                    ? null
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.investmentColor
                                      : theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(_getTypeIcon(type), size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    type.displayName,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          isSelected ? AppColors.white : null,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                              .animate()
                              .fadeIn(
                                  delay: (250 +
                                          InvestmentType.values
                                                  .toList()
                                                  .indexOf(type) *
                                              20)
                                      .ms)
                              .scale();
                        }).toList(),
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      _buildAnimatedTextField(
                        _institutionController,
                        'Institution (optional)',
                        Icons.business,
                        450,
                        helperText: 'e.g., Bank Name, SACCO, Broker',
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Initial Investment - Full Row
                      _buildAnimatedTextField(
                        _initialInvestmentController,
                        'Initial Investment',
                        Icons.money,
                        500,
                        keyboardType: TextInputType.number,
                        helperText: 'Amount in Ugandan Shillings (UGX)',
                        prefixText: 'UGX ',
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Expected Return - Full Row
                      _buildAnimatedTextField(
                        _expectedReturnController,
                        'Expected Return',
                        Icons.trending_up,
                        550,
                        keyboardType: TextInputType.number,
                        helperText:
                            'Expected amount in Ugandan Shillings (UGX)',
                        prefixText: 'UGX ',
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Risk Level
                      Text(
                        'Risk Level',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ).animate().fadeIn(delay: 600.ms),
                      const SizedBox(height: AppTheme.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: RiskLevel.values.map((risk) {
                          final isSelected = _selectedRisk == risk;
                          return InkWell(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                            onTap: () => setState(() => _selectedRisk = risk),
                            child: AnimatedContainer(
                              duration: 200.ms,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? LinearGradient(
                                        colors: [
                                          _getRiskColor(risk),
                                          _getRiskColor(risk).withOpacity(0.8),
                                        ],
                                      )
                                    : null,
                                color: isSelected
                                    ? null
                                    : theme.colorScheme.surfaceContainerHighest,
                                borderRadius:
                                    BorderRadius.circular(AppTheme.radiusLg),
                                border: Border.all(
                                  color: isSelected
                                      ? _getRiskColor(risk)
                                      : theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Text(
                                risk.name.toUpperCase(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isSelected ? AppColors.white : null,
                                  fontWeight: isSelected
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                              ),
                            )
                                .animate()
                                .fadeIn(
                                    delay: (600 +
                                            RiskLevel.values
                                                    .toList()
                                                    .indexOf(risk) *
                                                30)
                                        .ms)
                                .scale(),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Maturity Date
                      Container(
                        padding: const EdgeInsets.all(AppTheme.spaceLg),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.calendar_today,
                            color: _maturityDate != null
                                ? AppColors.investmentColor
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          title: Text(
                            _maturityDate != null
                                ? 'Maturity: ${_maturityDate!.year}-${_maturityDate!.month.toString().padLeft(2, '0')}-${_maturityDate!.day.toString().padLeft(2, '0')}'
                                : 'Maturity Date (optional)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: _maturityDate != null
                                  ? AppColors.investmentColor
                                  : null,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate: _maturityDate ?? DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate: DateTime(2050),
                            );
                            if (date != null) {
                              setState(() => _maturityDate = date);
                            }
                          },
                        ),
                      ).animate().fadeIn(delay: 700.ms),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Interest Rate - Full Row
                      _buildAnimatedTextField(
                        _interestRateController,
                        'Interest Rate %',
                        Icons.percent,
                        750,
                        keyboardType: TextInputType.number,
                        helperText:
                            'Annual interest rate as percentage (e.g., 5.5 for 5.5%)',
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Account Number - Full Row
                      _buildAnimatedTextField(
                        _accountNumberController,
                        'Account #',
                        Icons.account_balance,
                        800,
                        helperText: 'Optional account number',
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      _buildAnimatedTextField(
                        _notesController,
                        'Notes',
                        Icons.note,
                        850,
                        maxLines: 2,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceLg),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ).animate().fadeIn(delay: 900.ms),
                  const SizedBox(width: AppTheme.spaceLg),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            AppColors.investmentColor,
                            AppColors.primaryBlueDark,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                      ),
                      child: ElevatedButton(
                        onPressed: _save,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusMd),
                          ),
                        ),
                        child: const Text('Save'),
                      ),
                    ),
                  ).animate().fadeIn(delay: 950.ms).scale(),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedTextField(
    TextEditingController controller,
    String label,
    IconData icon,
    int delay, {
    String? hintText,
    String? helperText,
    String? prefixText,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return StyledFormField(
      controller: controller,
      labelText: label,
      prefixIcon: icon,
      hintText: hintText,
      helperText: helperText,
      prefixText: prefixText,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
    ).animate().fadeIn(delay: delay.ms).slideX(begin: -0.1);
  }

  IconData _getTypeIcon(InvestmentType type) {
    switch (type) {
      case InvestmentType.realEstate:
      case InvestmentType.rentalProperty:
        return Icons.home;
      case InvestmentType.agriculture:
      case InvestmentType.farming:
        return Icons.agriculture;
      case InvestmentType.stocks:
        return Icons.show_chart;
      case InvestmentType.bonds:
        return Icons.description;
      case InvestmentType.mutualFunds:
        return Icons.pie_chart;
      case InvestmentType.cryptocurrency:
        return Icons.currency_bitcoin;
      case InvestmentType.business:
        return Icons.business;
      case InvestmentType.commodities:
        return Icons.inventory_2;
      case InvestmentType.fixedDeposit:
        return Icons.lock_clock;
      case InvestmentType.nssf:
        return Icons.account_balance;
      case InvestmentType.reit:
        return Icons.apartment;
      case InvestmentType.livestock:
        return Icons.pets;
      case InvestmentType.other:
        return Icons.help_outline;
    }
  }

  Color _getRiskColor(RiskLevel risk) {
    switch (risk) {
      case RiskLevel.low:
        return AppColors.secondaryGreen;
      case RiskLevel.medium:
        return AppColors.primaryOrange;
      case RiskLevel.high:
        return AppColors.primaryRed;
      case RiskLevel.veryHigh:
        return AppColors.primaryRedDark;
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(investmentsNotifierProvider.notifier)
        .addInvestment(
          streamName: _nameController.text,
          type: _selectedType,
          initialInvestment: double.tryParse(
                  _initialInvestmentController.text.replaceAll(',', '')) ??
              0.0,
          institution: _institutionController.text.isEmpty
              ? null
              : _institutionController.text,
          riskLevel: _selectedRisk,
          maturityDate: _maturityDate,
          expectedReturn: _expectedReturnController.text.isEmpty
              ? null
              : double.tryParse(_expectedReturnController.text),
          accountNumber: _accountNumberController.text.isEmpty
              ? null
              : _accountNumberController.text,
          interestRate: _interestRateController.text.isEmpty
              ? null
              : double.tryParse(_interestRateController.text),
          notes: _notesController.text.isEmpty ? null : _notesController.text,
        );

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: AppColors.white),
              SizedBox(width: AppTheme.spaceMd),
              Text('Investment saved successfully'),
            ],
          ),
          backgroundColor: AppColors.investmentColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
        ),
      );
    }
  }
}

// Update Value Dialog
class UpdateValueDialog extends ConsumerStatefulWidget {
  final dynamic investment;

  const UpdateValueDialog({super.key, required this.investment});

  @override
  ConsumerState<UpdateValueDialog> createState() => _UpdateValueDialogState();
}

class _UpdateValueDialogState extends ConsumerState<UpdateValueDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final _valueController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: 300.ms,
    )..forward();
    _valueController.text = widget.investment.currentValue.toString();
  }

  @override
  void dispose() {
    _controller.dispose();
    _valueController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScaleTransition(
      scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      child: AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.investmentColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: const Icon(Icons.update, color: AppColors.white),
            ).animate().scale(),
            const SizedBox(width: AppTheme.spaceLg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Update Value',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 100.ms),
                  Text(
                    widget.investment.name,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ).animate().fadeIn(delay: 150.ms),
                ],
              ),
            ),
          ],
        ),
        content: TextField(
          controller: _valueController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'New Value',
            prefixIcon: const Icon(Icons.money),
            prefixText: 'UGX ',
            helperText: 'Amount in Ugandan Shillings',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            ),
            filled: true,
          ),
        ).animate().fadeIn(delay: 200.ms),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ).animate().fadeIn(delay: 300.ms),
          FilledButton(
            onPressed: () async {
              if (_valueController.text.isEmpty) return;
              final newValue = double.tryParse(_valueController.text);
              if (newValue == null) return;
              final success = await ref
                  .read(investmentsNotifierProvider.notifier)
                  .updateCurrentValue(widget.investment.id, newValue);
              if (mounted) {
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle,
                              color: AppColors.white),
                          const SizedBox(width: AppTheme.spaceMd),
                          Text(
                              'Updated to ${CurrencyFormatter.format(newValue)}'),
                        ],
                      ),
                      backgroundColor: AppColors.investmentColor,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.investmentColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 12,
              ),
            ),
            child: const Text('Update'),
          ).animate().fadeIn(delay: 350.ms).scale(),
        ],
      ),
    );
  }
}

// Contribution Dialog
class ContributionDialog extends ConsumerStatefulWidget {
  final dynamic investment;

  const ContributionDialog({super.key, required this.investment});

  @override
  ConsumerState<ContributionDialog> createState() => _ContributionDialogState();
}

class _ContributionDialogState extends ConsumerState<ContributionDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final _amountController = TextEditingController();
  final List<double> _quickAmounts = [1000, 5000, 10000, 50000];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: 300.ms,
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ScaleTransition(
      scale: CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
      child: AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusXl)),
        title: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.investmentColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: const Icon(Icons.add, color: AppColors.white),
            ).animate().scale(),
            const SizedBox(width: AppTheme.spaceLg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add Contribution',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 100.ms),
                  Text(
                    widget.investment.name,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ).animate().fadeIn(delay: 150.ms),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixIcon: const Icon(Icons.money),
                prefixText: 'UGX ',
                helperText: 'Amount in Ugandan Shillings',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                ),
                filled: true,
              ),
            ).animate().fadeIn(delay: 200.ms),
            const SizedBox(height: AppTheme.spaceLg),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickAmounts.map((amount) {
                return InkWell(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  onTap: () {
                    setState(() {
                      _amountController.text = amount.toString();
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.investmentColor.withOpacity(0.2),
                          AppColors.investmentColor.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(
                        color: AppColors.investmentColor.withOpacity(0.5),
                      ),
                    ),
                    child: Text(
                      CurrencyFormatter.formatCompact(amount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.investmentColor,
                      ),
                    ),
                  )
                      .animate()
                      .fadeIn(
                          delay: (250 + _quickAmounts.indexOf(amount) * 50).ms)
                      .scale(),
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ).animate().fadeIn(delay: 450.ms),
          FilledButton(
            onPressed: () async {
              if (_amountController.text.isEmpty) return;
              final amount = double.tryParse(_amountController.text);
              if (amount == null) return;
              // Add contribution logic here
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle, color: AppColors.white),
                        const SizedBox(width: AppTheme.spaceMd),
                        Text('Added ${CurrencyFormatter.format(amount)}'),
                      ],
                    ),
                    backgroundColor: AppColors.investmentColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.investmentColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 12,
              ),
            ),
            child: const Text('Add'),
          ).animate().fadeIn(delay: 500.ms).scale(),
        ],
      ),
    );
  }
}
