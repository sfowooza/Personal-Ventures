import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/colors.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../services/net_worth/net_worth_history_service.dart';
import '../../../../services/database/drift_service.dart';
import '../providers/net_worth_history_provider.dart';

class NetWorthHistoryScreen extends ConsumerStatefulWidget {
  const NetWorthHistoryScreen({super.key});

  @override
  ConsumerState<NetWorthHistoryScreen> createState() =>
      _NetWorthHistoryScreenState();
}

class _NetWorthHistoryScreenState extends ConsumerState<NetWorthHistoryScreen> {
  static const _periods = NetWorthPeriodFilter.values;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(netWorthHistoryNotifierProvider.notifier).loadHistory(6);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(netWorthHistoryNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Net Worth History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.camera_alt_outlined),
            tooltip: 'Take snapshot',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              await ref
                  .read(netWorthHistoryNotifierProvider.notifier)
                  .takeSnapshot();
              if (mounted) {
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Snapshot saved'),
                    duration: Duration(seconds: 2),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: state.isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: theme.colorScheme.primary,
              ),
            )
          : state.error != null
              ? _buildError(theme, state.error!)
              : RefreshIndicator(
                  onRefresh: () => ref
                      .read(netWorthHistoryNotifierProvider.notifier)
                      .loadHistory(state.period.months ?? 6),
                  child: state.snapshots.isEmpty
                      ? _buildEmpty(theme)
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                          children: [
                            _buildPeriodSelector(theme, state.period),
                            const SizedBox(height: 16),
                            _buildSummaryCard(theme, state),
                            const SizedBox(height: 16),
                            _buildChartCard(theme, state),
                            const SizedBox(height: 16),
                            _buildStatsRow(theme, state),
                            const SizedBox(height: 24),
                            _buildSnapshotListHeader(theme, state),
                            const SizedBox(height: 8),
                            ..._buildSnapshotList(theme, state),
                          ],
                        ),
                ),
    );
  }

  // --- Period selector ---

  Widget _buildPeriodSelector(ThemeData theme, NetWorthPeriodFilter selected) {
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _periods.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final p = _periods[index];
          final isSelected = p == selected;
          return GestureDetector(
            onTap: () => ref
                .read(netWorthHistoryNotifierProvider.notifier)
                .setPeriod(p.label),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected
                    ? theme.colorScheme.primary
                    : theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outlineVariant,
                ),
              ),
              child: Text(
                p.label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: isSelected
                      ? theme.colorScheme.onPrimary
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    ).animate().fadeIn().slideY(begin: -0.2);
  }

  // --- Summary card ---

  Widget _buildSummaryCard(ThemeData theme, NetWorthHistoryState state) {
    final isPositive = state.delta >= 0;
    final deltaColor = isPositive ? AppColors.secondaryGreen : theme.colorScheme.error;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Net Worth',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              CurrencyFormatter.format(state.currentNetWorth),
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Icon(
                  isPositive ? Icons.trending_up : Icons.trending_down,
                  color: deltaColor,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Text(
                  '${isPositive ? '+' : ''}${CurrencyFormatter.format(state.delta)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: deltaColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '(${state.deltaPercent.toStringAsFixed(1)}%)',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: deltaColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'vs start of ${state.period.label}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 100.ms).slideY(begin: 0.1);
  }

  // --- Chart ---

  Widget _buildChartCard(ThemeData theme, NetWorthHistoryState state) {
    final snapshots = state.snapshots;
    final lineColor = theme.colorScheme.primary;

    final spots = <FlSpot>[];
    for (var i = 0; i < snapshots.length; i++) {
      spots.add(FlSpot(i.toDouble(), snapshots[i].netWorth));
    }

    final minY = state.minNetWorth;
    final maxY = state.maxNetWorth;
    final yRange = (maxY - minY).abs();
    final yPad = yRange == 0 ? maxY * 0.1 : yRange * 0.1;
    final chartMinY = minY - yPad;
    final chartMaxY = maxY + yPad;

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 20, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Net Worth Trend',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 240,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: (snapshots.length - 1).toDouble().clamp(0, double.infinity),
                  minY: chartMinY,
                  maxY: chartMaxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: yRange == 0 ? null : yRange / 4,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: theme.colorScheme.outlineVariant.withOpacity(0.4),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 32,
                        interval: _labelInterval(snapshots.length),
                        getTitlesWidget: (value, meta) {
                          final idx = value.toInt();
                          if (idx < 0 || idx >= snapshots.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _formatDateLabel(snapshots[idx].snapshotDate),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontSize: 10,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 56,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            CurrencyFormatter.formatCompact(value),
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      curveSmoothness: 0.3,
                      color: lineColor,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            lineColor.withOpacity(0.25),
                            lineColor.withOpacity(0.02),
                          ],
                        ),
                      ),
                    ),
                  ],
                  lineTouchData: LineTouchData(
                    enabled: true,
                    touchTooltipData: LineTouchTooltipData(
                      tooltipPadding: const EdgeInsets.all(8),
                      tooltipMargin: 8,
                      getTooltipItems: (touchedSpots) {
                        return touchedSpots.map((spot) {
                          final idx = spot.spotIndex;
                          if (idx < 0 || idx >= snapshots.length) {
                            return null;
                          }
                          final snap = snapshots[idx];
                          return LineTooltipItem(
                            '${DateFormat('MMM d, y').format(snap.snapshotDate)}\n'
                            '${CurrencyFormatter.format(snap.netWorth)}',
                            theme.textTheme.bodySmall?.copyWith(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ) ??
                            const TextStyle(
                              color: AppColors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList();
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1);
  }

  double? _labelInterval(int count) {
    if (count <= 6) return 1;
    if (count <= 12) return 2;
    if (count <= 24) return 4;
    return (count / 6).ceilToDouble();
  }

  String _formatDateLabel(DateTime date) {
    return DateFormat('MMM d').format(date);
  }

  // --- Stats row ---

  Widget _buildStatsRow(ThemeData theme, NetWorthHistoryState state) {
    return Row(
      children: [
        Expanded(child: _buildStatCard(theme, 'Min', state.minNetWorth,
            AppColors.primaryOrange)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(theme, 'Max', state.maxNetWorth,
            AppColors.secondaryGreen)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(theme, 'Avg', state.avgNetWorth,
            theme.colorScheme.primary)),
      ],
    ).animate().fadeIn(delay: 300.ms).slideY(begin: 0.1);
  }

  Widget _buildStatCard(
    ThemeData theme,
    String label,
    double value,
    Color color,
  ) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        child: Column(
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                CurrencyFormatter.formatCompact(value),
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Snapshot list ---

  Widget _buildSnapshotListHeader(ThemeData theme, NetWorthHistoryState state) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'Snapshots',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            '${state.snapshots.length}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ).animate().fadeIn(delay: 400.ms);
  }

  List<Widget> _buildSnapshotList(ThemeData theme, NetWorthHistoryState state) {
    final snapshots = state.snapshots.reversed.toList(); // newest first
    final widgets = <Widget>[];

    for (var i = 0; i < snapshots.length; i++) {
      final snap = snapshots[i];
      final isLatest = i == 0;
      final prev = i < snapshots.length - 1 ? snapshots[i + 1] : null;
      final delta = prev != null ? snap.netWorth - prev.netWorth : null;

      widgets.add(
        _buildSnapshotTile(theme, snap, delta, isLatest, i),
      );
    }
    return widgets;
  }

  Widget _buildSnapshotTile(
    ThemeData theme,
    NetWorthHistoryData snap,
    double? delta,
    bool isLatest,
    int index,
  ) {
    final isPositive = (delta ?? 0) >= 0;
    final deltaColor = delta == null
        ? theme.colorScheme.onSurfaceVariant
        : isPositive
            ? AppColors.secondaryGreen
            : theme.colorScheme.error;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant.withOpacity(0.3),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withOpacity(0.1),
          child: Icon(
            isLatest ? Icons.star : Icons.history,
            color: theme.colorScheme.primary,
            size: 20,
          ),
        ),
        title: Text(
          DateFormat('EEE, MMM d, y').format(snap.snapshotDate),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          CurrencyFormatter.format(snap.netWorth),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        trailing: delta == null
            ? Text(
                '—',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isPositive ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: deltaColor,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '${isPositive ? '+' : ''}${CurrencyFormatter.formatCompact(delta)}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: deltaColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    ).animate().fadeIn(delay: (500 + index * 40).ms).slideX(begin: -0.2, duration: 300.ms, curve: Curves.easeOutCubic);
  }

  // --- Empty / error ---

  Widget _buildEmpty(ThemeData theme) {
    return ListView(
      children: [
        const SizedBox(height: 120),
        Center(
          child: Column(
            children: [
              Icon(
                Icons.show_chart,
                size: 72,
                color: theme.colorScheme.primary.withOpacity(0.3),
              ).animate().fadeIn(duration: 500.ms).scale(begin: const Offset(0.9, 0.9)),
              const SizedBox(height: 16),
              Text(
                'No snapshots yet',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ).animate().fadeIn(delay: 100.ms, duration: 300.ms),
              const SizedBox(height: 8),
              Text(
                'Take a snapshot to start tracking your net worth over time.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ).animate().fadeIn(delay: 200.ms, duration: 300.ms),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => ref
                    .read(netWorthHistoryNotifierProvider.notifier)
                    .takeSnapshot(),
                icon: const Icon(Icons.camera_alt),
                label: const Text('Take Snapshot'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildError(ThemeData theme, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: theme.colorScheme.error),
            const SizedBox(height: 16),
            Text(
              'Something went wrong',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => ref
                  .read(netWorthHistoryNotifierProvider.notifier)
                  .loadHistory(6),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
