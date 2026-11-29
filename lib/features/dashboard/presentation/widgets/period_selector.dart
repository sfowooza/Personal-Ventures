import 'package:flutter/material.dart';
import 'package:personal_ventures/core/animations/animation_utils.dart';
import 'package:personal_ventures/core/constants/text_styles.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: theme.colorScheme.primary.withOpacity(0.15),
          width: 1,
        ),
        boxShadow: AppTheme.shadowSubtle,
      ),
      child: Column(
        children: _buildPeriodContent(context, theme, periodState, notifier),
      ),
    );
  }

  List<Widget> _buildPeriodContent(
    BuildContext context,
    ThemeData theme,
    PeriodFilterState periodState,
    PeriodFilterNotifier notifier,
  ) {
    final reduceMotion = useReducedMotion(context);
    return [
      // Granularity chips
      Row(
        children: PeriodFilter.values.map((p) {
          final selected = periodState.period == p;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppTheme.spaceXs),
              child: ChoiceChip(
                label: Center(child: Text(p.displayName)),
                selected: selected,
                onSelected: (_) => notifier.setPeriod(p),
                selectedColor: theme.colorScheme.primary,
                labelStyle: AppTextStyles.label(context).copyWith(
                  color: selected
                      ? Colors.white
                      : theme.colorScheme.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                  side: BorderSide(
                    color: selected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
      const SizedBox(height: AppTheme.spaceSm),
      // Prev / Label / Next row
      Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left, size: 22),
            onPressed: notifier.previous,
            tooltip: 'Previous ${periodState.period.displayName}',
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
              ).animate().fadeIn(
                  duration: Duration(milliseconds: reduceMotion ? 0 : 200)),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right, size: 22),
            onPressed: notifier.next,
            tooltip: 'Next ${periodState.period.displayName}',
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
            label: Text('Today', style: AppTextStyles.label(context)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceMd,
                vertical: AppTheme.spaceXs,
              ),
            ),
          ),
        ),
    ];
  }
}
