import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// Shimmer loading widget for skeleton screens
class ShimmerLoading extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerLoading({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultBaseColor =
        baseColor ?? theme.colorScheme.surfaceContainerHighest;
    final defaultHighlightColor = highlightColor ?? theme.colorScheme.surface;

    return Shimmer.fromColors(
      baseColor: defaultBaseColor,
      highlightColor: defaultHighlightColor,
      // The skeleton sweep steps aside when the OS requests reduced motion.
      enabled: !useReducedMotion(context),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: defaultBaseColor,
          borderRadius:
              borderRadius ?? BorderRadius.circular(AppTheme.radiusXs),
        ),
      ),
    );
  }
}

/// Skeleton card for loading state
class SkeletonCard extends StatelessWidget {
  final double? width;
  final double height;
  final EdgeInsetsGeometry? padding;
  final int lines;
  final bool showAvatar;

  const SkeletonCard({
    super.key,
    this.width,
    this.height = 100,
    this.padding,
    this.lines = 3,
    this.showAvatar = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultPadding =
        padding ?? const EdgeInsets.all(AppTheme.cardPadding);

    return Card(
      elevation: AppTheme.elevationNone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(color: theme.colorScheme.outlineVariant, width: 1),
      ),
      child: Container(
        width: width,
        height: height,
        padding: defaultPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showAvatar) ...[
              Row(
                children: [
                  const ShimmerLoading(
                    width: 48,
                    height: 48,
                    borderRadius: BorderRadius.all(Radius.circular(24)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ShimmerLoading(
                          width: double.infinity,
                          height: 16,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 8),
                        ShimmerLoading(
                          width: 120,
                          height: 12,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            ...List.generate(
              lines,
              (index) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ShimmerLoading(
                  width: index == lines - 1 ? 150 : double.infinity,
                  height: 12,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton list item
class SkeletonListItem extends StatelessWidget {
  final bool showLeading;
  final bool showTrailing;

  const SkeletonListItem({
    super.key,
    this.showLeading = true,
    this.showTrailing = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.spaceSm,
      ),
      child: Row(
        children: [
          if (showLeading) ...[
            const ShimmerLoading(
              width: 48,
              height: 48,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerLoading(
                  width: double.infinity,
                  height: 16,
                  borderRadius: BorderRadius.circular(4),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    ShimmerLoading(
                      width: 80,
                      height: 12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(width: 8),
                    ShimmerLoading(
                      width: 60,
                      height: 12,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (showTrailing) ...[
            const SizedBox(width: 16),
            ShimmerLoading(
              width: 80,
              height: 20,
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ],
      ),
    );
  }
}

/// Animated circular progress with shimmer effect
class ShimmerProgress extends StatelessWidget {
  final double progress;
  final double size;
  final Color? progressColor;
  final Color? backgroundColor;

  const ShimmerProgress({
    super.key,
    required this.progress,
    this.size = 60,
    this.progressColor,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultProgressColor = progressColor ?? theme.colorScheme.primary;
    final defaultBackgroundColor =
        backgroundColor ?? theme.colorScheme.surfaceContainerHighest;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background circle
          CircularProgressIndicator(
            value: 1.0,
            strokeWidth: 8,
            backgroundColor: defaultBackgroundColor,
            valueColor: AlwaysStoppedAnimation<Color>(defaultBackgroundColor),
          ),
          // Progress circle with shimmer
          Shimmer.fromColors(
            baseColor: defaultProgressColor.withOpacity(0.6),
            highlightColor: defaultProgressColor,
            enabled: !useReducedMotion(context),
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 8,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation<Color>(defaultProgressColor),
            ),
          ),
          // Center text
          Text(
            '${(progress * 100).toInt()}%',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
