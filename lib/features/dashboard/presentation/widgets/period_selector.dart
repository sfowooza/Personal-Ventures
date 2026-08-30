import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/period_filter_provider.dart';

/// A compact period selector with:
/// - Four granularity chips (Day / Week / Month / Year)
/// - Prev / Next arrows to move the reference date
/// - A label showing the current window (e.g. "July 2026", "Jul 13 – Jul 19, 2026")
/// - A "Today" reset button when the window is not the current one
///
/// Watches [periodFilterNotifierProvider] so any widget below it in the tree
/// re-fetches data for the new window automatically.
class PeriodSelector extends ConsumerWidget {
  const PeriodSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final periodState = ref.watch(periodFilterNotifierProvider);
    final notifier = ref.read(periodFilterNotifierProvider.notifier);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  theme.colorScheme.surface.withOpacity(0.8),
                  theme.colorScheme.surface.withOpacity(0.5),
                ],
              ),
            ),
            child: Column(
              children: _buildPeriodContent(theme, periodState, notifier),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPeriodContent(
    ThemeData theme,
    PeriodFilterState periodState,
    PeriodFilterNotifier notifier,
  ) {
    return [
      // Granularity chips
      Row(
        children: PeriodFilter.values.map((p) {
          final selected = periodState.period == p;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: ChoiceChip(
                label: Center(child: Text(p.displayName)),
                selected: selected,
                onSelected: (_) => notifier.setPeriod(p),
                selectedColor: theme.colorScheme.primary,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : theme.colorScheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 12,
                ),
                visualDensity: VisualDensity.compact,
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: 8),
      // Prev / Label / Next row
      Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, size: 22),
            onPressed: notifier.previous,
            tooltip: 'Previous ${periodState.period.displayName}',
            visualDensity: VisualDensity.compact,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          Expanded(
            child: GestureDetector(
              onTap: notifier.resetToNow,
              child: Text(
                periodState.label,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ).animate().fadeIn(duration: 200.ms),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, size: 22),
            onPressed: notifier.next,
            tooltip: 'Next ${periodState.period.displayName}',
            visualDensity: VisualDensity.compact,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
      if (!periodState.isCurrent)
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: TextButton.icon(
            onPressed: notifier.resetToNow,
            icon: const Icon(Icons.today, size: 16),
            label: const Text('Today', style: TextStyle(fontSize: 12)),
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            ),
          ),
        ),
    ];
  }
}
