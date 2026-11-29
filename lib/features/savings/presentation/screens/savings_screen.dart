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
import '../providers/savings_provider.dart';

class SavingsScreen extends ConsumerStatefulWidget {
  const SavingsScreen({super.key});

  @override
  ConsumerState<SavingsScreen> createState() => _SavingsScreenState();
}

class _SavingsScreenState extends ConsumerState<SavingsScreen>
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
      ref.read(savingsNotifierProvider.notifier).refresh();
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
    final savingsState = ref.watch(savingsNotifierProvider);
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
                'Savings',
                style: AppTextStyles.headline(context).copyWith(
                  color: Colors.white,
                  shadows: [
                    Shadow(
                      offset: const Offset(0, 2),
                      blurRadius: 4,
                      color: Colors.black.withOpacity(0.3),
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
                            AppColors.savingsColor,
                            AppColors.savingsColor.withOpacity(0.7),
                            AppColors.secondaryGreen,
                          ],
                        ),
                      ),
                    );
                    if (reduceMotion) return header;
                    return header
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(
                          duration: 3000.ms,
                          color: Colors.white.withOpacity(0.3),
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
                        color: Colors.white.withOpacity(0.1),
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
                        color: Colors.white.withOpacity(0.1),
                      ),
                    ).animate().scale(
                        delay: 200.ms,
                        duration: 800.ms,
                        curve: Curves.elasticOut),
                  ),

                  // Total Balance Display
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
                            color: Colors.white.withOpacity(0.2),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                            border: Border.all(
                              color: Colors.white.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Text(
                            'Total Savings',
                            style: AppTextStyles.body(context).copyWith(
                              color: Colors.white.withOpacity(0.9),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ).animate().fadeIn(delay: 200.ms).slideY(begin: -0.3),
                        const SizedBox(height: AppTheme.spaceLg),
                        if (savingsState.isLoading)
                          const SizedBox(
                            width: 40,
                            height: 40,
                            child: CircularProgressIndicator(
                              color: Colors.white,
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
                                    savingsState.totalBalance),
                                style: AppTextStyles.display(context).copyWith(
                                  fontSize: 42,
                                  color: Colors.white,
                                  shadows: [
                                    Shadow(
                                      offset: const Offset(0, 4),
                                      blurRadius: 8,
                                      color: Color(0x40000000),
                                    ),
                                  ],
                                ),
                              ).animate().fadeIn(delay: 300.ms).scale(),
                            ],
                          ),
                        if (!savingsState.isLoading &&
                            savingsState.savings.isNotEmpty)
                          Padding(
                            padding:
                                const EdgeInsets.only(top: AppTheme.spaceMd),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.trending_up,
                                  color: Colors.white.withOpacity(0.9),
                                  size: 20,
                                ),
                                const SizedBox(width: AppTheme.spaceSm),
                                Text(
                                  '${savingsState.savings.length} Account${savingsState.savings.length > 1 ? 's' : ''}',
                                  style: AppTextStyles.body(context).copyWith(
                                    color: Colors.white.withOpacity(0.9),
                                    fontWeight: FontWeight.w500,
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
          if (savingsState.isLoading)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(
                      color: AppColors.savingsColor,
                    )
                        .animate()
                        .scale(duration: 1000.ms, curve: Curves.easeInOut)
                        .then()
                        .shimmer(duration: 1500.ms),
                    const SizedBox(height: AppTheme.spaceXl),
                    Text(
                      'Loading your savings...',
                      style: theme.textTheme.bodyLarge,
                    ).animate().fadeIn(delay: 300.ms),
                  ],
                ),
              ),
            )
          else if (savingsState.error != null)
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
                      'Error: ${savingsState.error}',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ).animate().fadeIn(),
                  ],
                ),
              ),
            )
          else if (savingsState.savings.isEmpty)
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
                            AppColors.savingsColor.withOpacity(0.2),
                            AppColors.savingsColor.withOpacity(0.1),
                          ],
                        ),
                      ),
                      child: Icon(
                        Icons.savings_outlined,
                        size: 64,
                        color: AppColors.savingsColor,
                      ),
                    )
                        .animate()
                        .scale(duration: 600.ms, curve: Curves.elasticOut)
                        .then()
                        .animate(onPlay: (controller) => controller.repeat())
                        .shimmer(
                            duration: 2000.ms,
                            color: Colors.white.withOpacity(0.3)),
                    const SizedBox(height: AppTheme.spaceXl),
                    Text(
                      'No savings accounts yet',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: AppTheme.spaceMd),
                    Text(
                      'Start your savings journey today',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ).animate().fadeIn(delay: 300.ms),
                    const SizedBox(height: AppTheme.spaceXxl),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.savingsColor,
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        boxShadow: AppTheme.shadowSubtle,
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () => _showAddSavingsDialog(context),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Your First Savings'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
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
                    // By Type Chart
                    if (savingsState.balanceByType.isNotEmpty)
                      _buildTypeChart(theme, savingsState.balanceByType),

                    const SizedBox(height: AppTheme.spaceXxl),

                    // Savings Accounts List Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Your Accounts',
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
                            color: AppColors.savingsColor.withOpacity(0.1),
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
                          ),
                          child: Text(
                            '${savingsState.savings.length} Total',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.savingsColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ).animate().fadeIn(delay: 100.ms).scale(),
                      ],
                    ),

                    const SizedBox(height: AppTheme.spaceLg),

                    // Savings Cards
                    ...savingsState.savings.asMap().entries.map((entry) {
                      final index = entry.key;
                      final savings = entry.value;
                      return _buildSavingsCard(
                        context,
                        theme,
                        savings,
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
                color: AppColors.savingsColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                boxShadow: AppTheme.shadowSubtle,
              ),
              child: FloatingActionButton.extended(
                onPressed: () => _showAddSavingsDialog(context),
                backgroundColor: Colors.transparent,
                elevation: 0,
                icon: const Icon(Icons.add),
                label: const Text('Add Savings'),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTypeChart(ThemeData theme, Map<SavingsType, double> byType) {
    final total = byType.values.reduce((a, b) => a + b);

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceXl),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withOpacity(0.5),
          width: 1,
        ),
        boxShadow: AppTheme.shadowSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Savings by Type',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ).animate().fadeIn(),
          const SizedBox(height: 20),
          Row(
            children: [
              // Animated Pie Chart
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 180,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      PieChart(
                        PieChartData(
                          sectionsSpace: 0,
                          centerSpaceRadius: 50,
                          sections: byType.entries.map((entry) {
                            return PieChartSectionData(
                              value: entry.value,
                              title: '',
                              radius: 70,
                              color: _getTypeColor(entry.key),
                              showTitle: false,
                            );
                          }).toList(),
                        ),
                      ).animate().fadeIn().scale(),
                      // Center Text
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            CurrencyFormatter.formatCompact(total),
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.savingsColor,
                            ),
                          ).animate().fadeIn(delay: 300.ms).scale(),
                          Text(
                            'Total',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ).animate().fadeIn(delay: 400.ms),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(width: 20),

              // Animated Legend
              Expanded(
                flex: 3,
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: AppTheme.spaceSm),
                  itemCount: byType.entries.length,
                  itemBuilder: (context, index) {
                    final entry = byType.entries.elementAt(index);
                    final percentage =
                        total > 0 ? (entry.value / total * 100) : 0.0;
                    return _buildLegendItem(
                      theme,
                      entry.key,
                      entry.value,
                      percentage,
                      index,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(
    ThemeData theme,
    SavingsType type,
    double value,
    double percentage,
    int index,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMd, vertical: AppTheme.spaceSm),
      decoration: BoxDecoration(
        color: _getTypeColor(type).withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: _getTypeColor(type),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: _getTypeColor(type).withOpacity(0.4),
                  blurRadius: 4,
                ),
              ],
            ),
          ).animate().scale(delay: (index * 50 + 200).ms),
          const SizedBox(width: AppTheme.spaceMd),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  type.displayName,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  '${percentage.toStringAsFixed(1)}%',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ).animate().fadeIn(delay: (index * 50 + 250).ms),
          Text(
            CurrencyFormatter.formatCompact(value),
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: _getTypeColor(type),
            ),
          ).animate().fadeIn(delay: (index * 50 + 300).ms),
        ],
      ),
    ).animate().fadeIn(delay: (index * 50 + 150).ms).slideX(begin: -0.2);
  }

  Widget _buildSavingsCard(
    BuildContext context,
    ThemeData theme,
    dynamic savings,
    int index,
  ) {
    final type = SavingsType.values.firstWhere(
      (e) => e.name == savings.type,
      orElse: () => SavingsType.other,
    );
    final progress = savings.targetAmount > 0
        ? (savings.currentBalance / savings.targetAmount * 100).clamp(0, 100)
        : 0.0;
    final typeColor = _getTypeColor(type);

    final hero = Hero(
      tag: 'savings_${savings.id}',
      child: GestureDetector(
        onTap: () => _showSavingsDetails(context, savings, type, typeColor),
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
              message: '${progress.toStringAsFixed(0)}%',
              color: progress >= 100
                  ? AppColors.secondaryGreen
                  : progress >= 50
                      ? AppColors.primaryOrange
                      : AppColors.primaryBlue,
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
                              type.icon,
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
                                savings.accountName,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 100).ms),
                              if (savings.institution != null)
                                Text(
                                  savings.institution!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                )
                                    .animate()
                                    .fadeIn(delay: (index * 100 + 150).ms),
                            ],
                          ),
                        ),
                        // Balance
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              CurrencyFormatter.format(savings.currentBalance),
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: typeColor,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                                .animate()
                                .fadeIn(delay: (index * 100 + 200).ms)
                                .scale(),
                            Text(
                              type.displayName,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ).animate().fadeIn(delay: (index * 100 + 250).ms),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Progress Bar
                    if (savings.targetAmount > 0)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Goal Progress',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 300).ms),
                              Text(
                                '${progress.toStringAsFixed(0)}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: typeColor,
                                ),
                              ).animate().fadeIn(delay: (index * 100 + 320).ms),
                            ],
                          ),
                          const SizedBox(height: AppTheme.spaceMd),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress / 100,
                              backgroundColor:
                                  theme.colorScheme.surfaceContainerHighest,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(typeColor),
                              minHeight: 10,
                            )
                                .animate()
                                .fadeIn(delay: (index * 100 + 350).ms)
                                .then()
                                .animate(
                                    onPlay: (controller) => controller.repeat())
                                .shimmer(
                                  duration: 2000.ms,
                                  color: Colors.white.withOpacity(0.5),
                                ),
                          ),
                          const SizedBox(height: AppTheme.spaceSm),
                          Text(
                            'Target: ${CurrencyFormatter.format(savings.targetAmount)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ).animate().fadeIn(delay: (index * 100 + 400).ms),
                        ],
                      ),

                    const SizedBox(height: 20),

                    // Action Buttons — Wrap keeps narrow screens overflow-free.
                    Wrap(
                      spacing: AppTheme.spaceMd,
                      runSpacing: AppTheme.spaceSm,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 96),
                          child: _ActionButton(
                            icon: Icons.add_circle_outline,
                            label: 'Add',
                            color: typeColor,
                            onTap: () =>
                                _showContributionDialog(context, savings),
                            index: index,
                            delay: 500,
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 96),
                          child: _ActionButton(
                            icon: Icons.remove_circle_outline,
                            label: 'Withdraw',
                            color: AppColors.expenseColor,
                            onTap: () => _showWithdrawDialog(context, savings),
                            index: index,
                            delay: 550,
                          ),
                        ),
                        _ActionButton(
                          icon: Icons.edit_outlined,
                          label: '',
                          color: theme.colorScheme.onSurfaceVariant,
                          onTap: () => _showEditSavingsDialog(context, savings),
                          index: index,
                          delay: 600,
                          isSmall: true,
                        ),
                        _ActionButton(
                          icon: Icons.delete_outline,
                          label: '',
                          color: theme.colorScheme.error,
                          onTap: () => _confirmDelete(context, savings),
                          index: index,
                          delay: 650,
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

  Color _getTypeColor(SavingsType type) {
    switch (type) {
      case SavingsType.nssf:
        return AppColors.primaryBlueDark;
      case SavingsType.sacco:
        return AppColors.secondaryGreen;
      case SavingsType.pension:
      case SavingsType.publicServicePension:
      case SavingsType.employerScheme:
      case SavingsType.umbrellaScheme:
        return AppColors.primaryPurpleDark;
      case SavingsType.emergencyFund:
        return AppColors.primaryRedDark;
      case SavingsType.goalBased:
        return AppColors.primaryOrangeDark;
      case SavingsType.childEducation:
        return AppColors.primaryPurpleDark;
      case SavingsType.retirement:
      case SavingsType.personalPension:
      case SavingsType.annuity:
      case SavingsType.providentFund:
        return AppColors.insuranceColor;
      case SavingsType.fixedDeposit:
        return AppColors.taxesColor;
      case SavingsType.chama:
        return AppColors.familyColor;
      case SavingsType.microfinance:
        return AppColors.primaryBlue;
      case SavingsType.moneyMarket:
        return AppColors.businessColor;
      case SavingsType.endowment:
        return AppColors.charityColor;
      case SavingsType.general:
      case SavingsType.other:
        return AppColors.grey600;
    }
  }

  void _showSavingsDetails(
    BuildContext context,
    dynamic savings,
    SavingsType type,
    Color typeColor,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SavingsDetailsSheet(
        savings: savings,
        type: type,
        typeColor: typeColor,
      ),
    );
  }

  void _showAddSavingsDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AddSavingsDialog(),
    );
  }

  void _showEditSavingsDialog(BuildContext context, dynamic savings) {
    showDialog(
      context: context,
      builder: (context) => AddSavingsDialog(savings: savings),
    );
  }

  void _showContributionDialog(BuildContext context, dynamic savings) {
    showDialog(
      context: context,
      builder: (context) => ContributionDialog(savings: savings),
    );
  }

  void _showWithdrawDialog(BuildContext context, dynamic savings) {
    showDialog(
      context: context,
      builder: (context) => WithdrawDialog(savings: savings),
    );
  }

  void _confirmDelete(BuildContext context, dynamic savings) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusLg)),
        title: const Text('Delete Savings?'),
        content:
            Text('Are you sure you want to delete "${savings.accountName}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final success = await ref
                  .read(savingsNotifierProvider.notifier)
                  .deleteSavings(savings.id);
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text(success ? 'Savings deleted' : 'Failed to delete'),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            },
            style:
                FilledButton.styleFrom(backgroundColor: AppColors.primaryRed),
            child: const Text('Delete'),
          ),
        ],
      ).animate().fadeIn(),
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

// Savings Details Bottom Sheet
class _SavingsDetailsSheet extends StatelessWidget {
  final dynamic savings;
  final SavingsType type;
  final Color typeColor;

  const _SavingsDetailsSheet({
    required this.savings,
    required this.type,
    required this.typeColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = savings.targetAmount > 0
        ? (savings.currentBalance / savings.targetAmount * 100).clamp(0, 100)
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
                    child: Icon(type.icon, color: typeColor, size: 32),
                  ).animate().scale(),
                  const SizedBox(width: AppTheme.spaceLg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          savings.accountName,
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ).animate().fadeIn(delay: 100.ms),
                        if (savings.institution != null)
                          Text(
                            savings.institution!,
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

              // Balance Card
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceXl),
                decoration: BoxDecoration(
                  color: typeColor,
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  boxShadow: AppTheme.shadowSubtle,
                ),
                child: Column(
                  children: [
                    Text(
                      'Current Balance',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ).animate().fadeIn(delay: 200.ms),
                    const SizedBox(height: AppTheme.spaceSm),
                    Text(
                      CurrencyFormatter.format(savings.currentBalance),
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ).animate().fadeIn(delay: 250.ms).scale(),
                    if (savings.targetAmount > 0) ...[
                      const SizedBox(height: AppTheme.spaceLg),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Target: ${CurrencyFormatter.format(savings.targetAmount)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white.withOpacity(0.9),
                            ),
                          ).animate().fadeIn(delay: 300.ms),
                          Text(
                            '${progress.toStringAsFixed(0)}%',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ).animate().fadeIn(delay: 320.ms),
                        ],
                      ),
                    ],
                  ],
                ),
              ).animate().fadeIn(delay: 200.ms).slideY(),

              const SizedBox(height: AppTheme.spaceXl),

              // Details
              if (savings.accountNumber != null ||
                  savings.interestRate != null ||
                  savings.maturityDate != null ||
                  savings.notes != null) ...[
                Text(
                  'Details',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ).animate().fadeIn(delay: 350.ms),
                const SizedBox(height: AppTheme.spaceMd),
                if (savings.accountNumber != null)
                  _DetailRow(
                    icon: Icons.account_balance,
                    label: 'Account Number',
                    value: savings.accountNumber!,
                    delay: 400,
                  ),
                if (savings.interestRate != null)
                  _DetailRow(
                    icon: Icons.percent,
                    label: 'Interest Rate',
                    value: '${savings.interestRate}%',
                    delay: 450,
                  ),
                if (savings.maturityDate != null)
                  _DetailRow(
                    icon: Icons.calendar_today,
                    label: 'Maturity Date',
                    value:
                        '${savings.maturityDate.year}-${savings.maturityDate.month.toString().padLeft(2, '0')}-${savings.maturityDate.day.toString().padLeft(2, '0')}',
                    delay: 500,
                  ),
                if (savings.notes != null)
                  _DetailRow(
                    icon: Icons.note,
                    label: 'Notes',
                    value: savings.notes!,
                    delay: 550,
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
                  ).animate().fadeIn(delay: 600.ms).slideX(begin: -0.2),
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
                  ).animate().fadeIn(delay: 650.ms).slideX(begin: 0.2),
                ],
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn().slideY(begin: 0.3);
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

// Add/Edit Savings Dialog
class AddSavingsDialog extends ConsumerStatefulWidget {
  final dynamic savings;

  const AddSavingsDialog({super.key, this.savings});

  @override
  ConsumerState<AddSavingsDialog> createState() => _AddSavingsDialogState();
}

class _AddSavingsDialogState extends ConsumerState<AddSavingsDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _dialogController;
  final _formKey = GlobalKey<FormState>();
  final _accountNameController = TextEditingController();
  final _accountNumberController = TextEditingController();
  final _institutionController = TextEditingController();
  final _currentBalanceController = TextEditingController();
  final _targetAmountController = TextEditingController();
  final _interestRateController = TextEditingController();
  final _notesController = TextEditingController();

  SavingsType _selectedType = SavingsType.general;
  DateTime? _maturityDate;

  @override
  void initState() {
    super.initState();
    _dialogController = AnimationController(
      vsync: this,
      duration: 300.ms,
    );
    _dialogController.forward();
    if (widget.savings != null) {
      _accountNameController.text = widget.savings.accountName;
      _accountNumberController.text = widget.savings.accountNumber ?? '';
      _institutionController.text = widget.savings.institution ?? '';
      _currentBalanceController.text = widget.savings.currentBalance.toString();
      _targetAmountController.text = widget.savings.targetAmount.toString();
      _interestRateController.text =
          widget.savings.interestRate?.toString() ?? '';
      _notesController.text = widget.savings.notes ?? '';
      _selectedType = SavingsType.values.firstWhere(
        (e) => e.name == widget.savings.type,
        orElse: () => SavingsType.general,
      );
      _maturityDate = widget.savings.maturityDate;
    }
  }

  @override
  void dispose() {
    _dialogController.dispose();
    _accountNameController.dispose();
    _accountNumberController.dispose();
    _institutionController.dispose();
    _currentBalanceController.dispose();
    _targetAmountController.dispose();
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
                          color: AppColors.savingsColor,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet,
                          color: Colors.white,
                        ),
                      ).animate().scale(),
                      const SizedBox(width: AppTheme.spaceLg),
                      Text(
                        widget.savings == null ? 'Add Savings' : 'Edit Savings',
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
                        _accountNameController,
                        'Account Name',
                        Icons.account_balance_wallet,
                        200,
                        validator: (v) => v!.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      // Type Selector with Chips
                      Text(
                        'Savings Type',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ).animate().fadeIn(delay: 250.ms),
                      const SizedBox(height: AppTheme.spaceMd),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: SavingsType.values.map((type) {
                          final isSelected = _selectedType == type;
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedType = type);
                            },
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLg),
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
                                          AppColors.savingsColor,
                                          AppColors.savingsColor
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
                                      ? AppColors.savingsColor
                                      : theme.colorScheme.outlineVariant,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(type.icon, size: 16),
                                  const SizedBox(width: 6),
                                  Text(
                                    type.displayName,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: isSelected ? Colors.white : null,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ).animate().fadeIn(
                                delay: (250 +
                                        SavingsType.values
                                                .toList()
                                                .indexOf(type) *
                                            30)
                                    .ms),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      _buildAnimatedTextField(
                        _institutionController,
                        'Institution (optional)',
                        Icons.business,
                        400,
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      Row(
                        children: [
                          Expanded(
                            child: _buildAnimatedTextField(
                              _currentBalanceController,
                              'Current Balance',
                              Icons.money,
                              500,
                              keyboardType: TextInputType.number,
                              validator: (v) => v!.isEmpty ? 'Required' : null,
                            ),
                          ),
                          const SizedBox(width: AppTheme.spaceLg),
                          Expanded(
                            child: _buildAnimatedTextField(
                              _targetAmountController,
                              'Target Amount',
                              Icons.flag,
                              550,
                              keyboardType: TextInputType.number,
                              validator: (v) => v!.isEmpty ? 'Required' : null,
                            ),
                          ),
                        ],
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
                                ? AppColors.savingsColor
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          title: Text(
                            _maturityDate != null
                                ? 'Maturity: ${_maturityDate!.year}-${_maturityDate!.month.toString().padLeft(2, '0')}-${_maturityDate!.day.toString().padLeft(2, '0')}'
                                : 'Maturity Date (optional)',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: _maturityDate != null
                                  ? AppColors.savingsColor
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
                      ).animate().fadeIn(delay: 600.ms),
                      const SizedBox(height: AppTheme.spaceLg),

                      _buildAnimatedTextField(
                        _interestRateController,
                        'Interest Rate % (optional)',
                        Icons.percent,
                        650,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: AppTheme.spaceLg),

                      _buildAnimatedTextField(
                        _notesController,
                        'Notes (optional)',
                        Icons.note,
                        700,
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
                  ).animate().fadeIn(delay: 750.ms),
                  const SizedBox(width: AppTheme.spaceLg),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.savingsColor,
                            AppColors.secondaryGreen,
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
                  ).animate().fadeIn(delay: 800.ms).scale(),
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
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return StyledFormField(
      controller: controller,
      labelText: label,
      prefixIcon: icon,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
    ).animate().fadeIn(delay: delay.ms).slideX(begin: -0.1);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref.read(savingsNotifierProvider.notifier).addSavings(
          accountName: _accountNameController.text,
          type: _selectedType,
          accountNumber: _accountNumberController.text.isEmpty
              ? null
              : _accountNumberController.text,
          institution: _institutionController.text.isEmpty
              ? null
              : _institutionController.text,
          currentBalance: double.tryParse(
                  _currentBalanceController.text.replaceAll(',', '')) ??
              0.0,
          targetAmount: double.tryParse(
                  _targetAmountController.text.replaceAll(',', '')) ??
              0.0,
          interestRate: _interestRateController.text.isEmpty
              ? null
              : double.tryParse(_interestRateController.text),
          maturityDate: _maturityDate,
          notes: _notesController.text.isEmpty ? null : _notesController.text,
        );

    if (success && mounted) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: AppTheme.spaceMd),
              Text('Savings saved successfully'),
            ],
          ),
          backgroundColor: AppColors.savingsColor,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusSm)),
        ),
      );
    }
  }
}

// Contribution Dialog
class ContributionDialog extends ConsumerStatefulWidget {
  final dynamic savings;

  const ContributionDialog({super.key, required this.savings});

  @override
  ConsumerState<ContributionDialog> createState() => _ContributionDialogState();
}

class _ContributionDialogState extends ConsumerState<ContributionDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final _amountController = TextEditingController();
  final List<double> _quickAmounts = [100, 500, 1000, 5000];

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
                color: AppColors.savingsColor,
                borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              ),
              child: const Icon(Icons.add, color: Colors.white),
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
                    widget.savings.accountName,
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
                prefixText: 'KES ',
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
                  onTap: () {
                    setState(() {
                      _amountController.text = amount.toString();
                    });
                  },
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppColors.savingsColor.withOpacity(0.2),
                          AppColors.savingsColor.withOpacity(0.1),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      border: Border.all(
                        color: AppColors.savingsColor.withOpacity(0.5),
                      ),
                    ),
                    child: Text(
                      CurrencyFormatter.formatCompact(amount),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.savingsColor,
                      ),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(
                        delay: (250 + _quickAmounts.indexOf(amount) * 50).ms)
                    .scale();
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
              final success = await ref
                  .read(savingsNotifierProvider.notifier)
                  .addContribution(widget.savings.id, amount);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        const Icon(Icons.check_circle, color: Colors.white),
                        const SizedBox(width: AppTheme.spaceMd),
                        Text('Added ${CurrencyFormatter.format(amount)}'),
                      ],
                    ),
                    backgroundColor: AppColors.savingsColor,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                    ),
                  ),
                );
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.savingsColor,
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

// Withdraw Dialog
class WithdrawDialog extends ConsumerStatefulWidget {
  final dynamic savings;

  const WithdrawDialog({super.key, required this.savings});

  @override
  ConsumerState<WithdrawDialog> createState() => _WithdrawDialogState();
}

class _WithdrawDialogState extends ConsumerState<WithdrawDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  final _amountController = TextEditingController();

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
                gradient: LinearGradient(
                  colors: [
                    AppColors.expenseColor,
                    AppColors.expenseColor.withOpacity(0.7),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(Icons.remove, color: Colors.white),
            ).animate().scale(),
            const SizedBox(width: AppTheme.spaceLg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Withdraw',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ).animate().fadeIn(delay: 100.ms),
                  Text(
                    'Available: ${CurrencyFormatter.format(widget.savings.currentBalance)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.savingsColor,
                    ),
                  ).animate().fadeIn(delay: 150.ms),
                ],
              ),
            ),
          ],
        ),
        content: TextField(
          controller: _amountController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: 'Amount',
            prefixIcon: const Icon(Icons.money),
            prefixText: 'KES ',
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
              if (_amountController.text.isEmpty) return;
              final amount = double.tryParse(_amountController.text);
              if (amount == null) return;
              final success = await ref
                  .read(savingsNotifierProvider.notifier)
                  .withdraw(widget.savings.id, amount);
              if (mounted) {
                if (success) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Row(
                        children: [
                          const Icon(Icons.check_circle, color: Colors.white),
                          const SizedBox(width: AppTheme.spaceMd),
                          Text('Withdrew ${CurrencyFormatter.format(amount)}'),
                        ],
                      ),
                      backgroundColor: AppColors.savingsColor,
                      behavior: SnackBarBehavior.floating,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radiusSm),
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Insufficient balance'),
                      backgroundColor: AppColors.primaryRed,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.expenseColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 32,
                vertical: 12,
              ),
            ),
            child: const Text('Withdraw'),
          ).animate().fadeIn(delay: 350.ms).scale(),
        ],
      ),
    );
  }
}
