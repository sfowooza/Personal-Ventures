import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// A customizable shimmer loading skeleton widget.
///
/// This widget provides beautiful loading placeholders that shimmer
/// with a gradient effect, perfect for skeleton loading states.
///
/// Example usage:
/// ```dart
/// ShimmerWidget.rectangular(
///   width: 200,
///   height: 20,
/// )
/// ```
class ShimmerWidget extends StatelessWidget {
  /// Width of the shimmer widget
  final double? width;

  /// Height of the shimmer widget
  final double? height;

  /// Border radius of the shimmer widget
  final double borderRadius;

  /// Base color of the shimmer effect
  final Color? baseColor;

  /// Highlight color of the shimmer effect
  final Color? highlightColor;

  /// Duration of one shimmer cycle
  final Duration duration;

  /// Direction of the shimmer animation
  final ShimmerDirection direction;

  /// Whether the shimmer is enabled
  final bool enabled;

  const ShimmerWidget({
    super.key,
    this.width,
    this.height,
    this.borderRadius = AppTheme.radiusXs,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1500),
    this.direction = ShimmerDirection.ltr,
    this.enabled = true,
  });

  /// Creates a rectangular shimmer widget.
  ///
  /// Useful for text lines, buttons, or card content.
  static Widget rectangular({
    double? width,
    double? height = 16,
    double borderRadius = AppTheme.radiusXs,
    Color? baseColor,
    Color? highlightColor,
    Duration duration = const Duration(milliseconds: 1500),
    ShimmerDirection direction = ShimmerDirection.ltr,
    bool enabled = true,
    Key? key,
  }) {
    return ShimmerWidget(
      key: key,
      width: width,
      height: height,
      borderRadius: borderRadius,
      baseColor: baseColor,
      highlightColor: highlightColor,
      duration: duration,
      direction: direction,
      enabled: enabled,
    );
  }

  /// Creates a circular shimmer widget.
  ///
  /// Useful for avatars, icons, or circular progress indicators.
  static Widget circular({
    double? size = 50,
    Color? baseColor,
    Color? highlightColor,
    Duration duration = const Duration(milliseconds: 1500),
    ShimmerDirection direction = ShimmerDirection.ltr,
    bool enabled = true,
    Key? key,
  }) {
    return ShimmerWidget(
      key: key,
      width: size,
      height: size,
      borderRadius: size! / 2,
      baseColor: baseColor,
      highlightColor: highlightColor,
      duration: duration,
      direction: direction,
      enabled: enabled,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveBaseColor = baseColor ?? theme.colorScheme.surface;
    final effectiveHighlightColor =
        highlightColor ?? theme.colorScheme.surface.withOpacity(0.8);

    return Shimmer.fromColors(
      baseColor: effectiveBaseColor,
      highlightColor: effectiveHighlightColor,
      period: duration,
      direction: direction,
      // Skeleton sweep steps aside when the OS requests reduced motion.
      enabled: enabled && !useReducedMotion(context),
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: effectiveBaseColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      ),
    );
  }
}

/// A card-shaped shimmer widget with multiple content placeholders.
///
/// This widget simulates a card layout with title, subtitle, and content
/// placeholders, perfect for list items or detail views.
///
/// Example usage:
/// ```dart
/// ShimmerCard(
///   showAvatar: true,
///   linesOfText: 3,
/// )
/// ```
class ShimmerCard extends StatelessWidget {
  /// Width of the card
  final double? width;

  /// Whether to show an avatar placeholder
  final bool showAvatar;

  /// Size of the avatar placeholder
  final double avatarSize;

  /// Number of text line placeholders
  final int linesOfText;

  /// Whether to show an action button placeholder
  final bool showActionButton;

  /// Padding around the card content
  final EdgeInsetsGeometry? padding;

  /// Border radius of the card
  final double borderRadius;

  /// Base color for shimmer effect
  final Color? baseColor;

  /// Highlight color for shimmer effect
  final Color? highlightColor;

  const ShimmerCard({
    super.key,
    this.width,
    this.showAvatar = true,
    this.avatarSize = 40,
    this.linesOfText = 3,
    this.showActionButton = true,
    this.padding,
    this.borderRadius = AppTheme.radiusSm,
    this.baseColor,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      width: width,
      padding: padding ?? const EdgeInsets.all(AppTheme.cardPadding),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showAvatar) ...[
            ShimmerWidget.circular(
              size: avatarSize,
              baseColor: baseColor,
              highlightColor: highlightColor,
            ),
            const SizedBox(width: AppTheme.spaceMd),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title placeholder
                ShimmerWidget.rectangular(
                  width: 150,
                  height: 16,
                  baseColor: baseColor,
                  highlightColor: highlightColor,
                ),
                const SizedBox(height: AppTheme.spaceSm),
                // Text line placeholders
                ...List.generate(
                  linesOfText,
                  (index) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ShimmerWidget.rectangular(
                      width: index == linesOfText - 1 ? 100 : double.infinity,
                      height: 12,
                      baseColor: baseColor,
                      highlightColor: highlightColor,
                    ),
                  ),
                ),
                if (showActionButton) ...[
                  const SizedBox(height: 12),
                  ShimmerWidget.rectangular(
                    width: 80,
                    height: 28,
                    borderRadius: 6,
                    baseColor: baseColor,
                    highlightColor: highlightColor,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A list of shimmer cards, useful for placeholder list views.
///
/// Example usage:
/// ```dart
/// ShimmerList(
///   itemCount: 5,
///   showAvatar: true,
/// )
/// ```
class ShimmerList extends StatelessWidget {
  /// Number of shimmer cards to display
  final int itemCount;

  /// Whether to show avatars in cards
  final bool showAvatar;

  /// Number of text lines per card
  final int linesOfText;

  /// Whether to show action buttons
  final bool showActionButton;

  /// Padding around the list
  final EdgeInsetsGeometry? padding;

  /// Spacing between cards
  final double spacing;

  const ShimmerList({
    super.key,
    required this.itemCount,
    this.showAvatar = true,
    this.linesOfText = 2,
    this.showActionButton = false,
    this.padding,
    this.spacing = AppTheme.spaceSm,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: padding ?? const EdgeInsets.all(AppTheme.cardPadding),
      itemCount: itemCount,
      separatorBuilder: (context, index) => SizedBox(height: spacing),
      itemBuilder: (context, index) {
        return ShimmerCard(
          showAvatar: showAvatar,
          linesOfText: linesOfText,
          showActionButton: showActionButton,
        );
      },
    );
  }
}

/// A grid of shimmer widgets, useful for placeholder grid layouts.
///
/// Example usage:
/// ```dart
/// ShimmerGrid(
///   crossAxisCount: 2,
///   itemCount: 4,
/// )
/// ```
class ShimmerGrid extends StatelessWidget {
  /// Number of columns in the grid
  final int crossAxisCount;

  /// Number of shimmer items
  final int itemCount;

  /// Aspect ratio of each grid item
  final double childAspectRatio;

  /// Cross axis spacing
  final double crossAxisSpacing;

  /// Main axis spacing
  final double mainAxisSpacing;

  /// Padding around the grid
  final EdgeInsetsGeometry? padding;

  /// Whether to show circular items
  final bool circularItems;

  const ShimmerGrid({
    super.key,
    required this.crossAxisCount,
    required this.itemCount,
    this.childAspectRatio = 1.0,
    this.crossAxisSpacing = AppTheme.spaceSm,
    this.mainAxisSpacing = AppTheme.spaceSm,
    this.padding,
    this.circularItems = false,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: padding ?? const EdgeInsets.all(AppTheme.cardPadding),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        childAspectRatio: childAspectRatio,
        crossAxisSpacing: crossAxisSpacing,
        mainAxisSpacing: mainAxisSpacing,
      ),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (circularItems) {
          return ShimmerWidget.circular();
        } else {
          return ShimmerWidget.rectangular();
        }
      },
    );
  }
}
