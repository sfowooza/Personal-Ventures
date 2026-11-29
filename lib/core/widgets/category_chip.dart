import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// A category chip widget with icon, color coding, and selection animations.
///
/// Perfect for expense categories, filters, or selectable tags with visual distinction.
///
/// Example usage:
/// ```dart
/// CategoryChip(
///   icon: Icons.food_bank,
///   label: 'Food',
///   color: Colors.orange,
///   isSelected: true,
///   onTap: () => print('Category selected'),
/// )
/// ```
class CategoryChip extends StatefulWidget {
  /// Icon representing the category
  final IconData icon;

  /// Label text for the category
  final String label;

  /// Primary color for the category
  final Color color;

  /// Callback when the chip is tapped
  final VoidCallback? onTap;

  /// Whether the chip is currently selected
  final bool isSelected;

  /// Width of the chip
  final double? width;

  /// Height of the chip
  final double? height;

  /// Border radius of the chip
  final double borderRadius;

  /// Icon size
  final double iconSize;

  /// Label text style
  final TextStyle? labelStyle;

  /// Padding around the chip content
  final EdgeInsetsGeometry? padding;

  /// Background color when not selected
  final Color? backgroundColor;

  /// Animation duration for selection
  final Duration animationDuration;

  /// Whether to show the icon
  final bool showIcon;

  /// Icon position (left or right of label)
  final IconPosition iconPosition;

  /// Border color when selected
  final Color? selectedBorderColor;

  /// Border width
  final double borderWidth;

  const CategoryChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    this.onTap,
    this.isSelected = false,
    this.width,
    this.height,
    this.borderRadius = 24,
    this.iconSize = 20,
    this.labelStyle,
    this.padding,
    this.backgroundColor,
    this.animationDuration = const Duration(milliseconds: 200),
    this.showIcon = true,
    this.iconPosition = IconPosition.left,
    this.selectedBorderColor,
    this.borderWidth = 2,
  });

  @override
  State<CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<CategoryChip> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    // Tinted resting tile + solid selected tile keeps category color semantic
    // without relying on a full-color block for every chip.
    final effectiveBackgroundColor =
        widget.backgroundColor ?? widget.color.withOpacity(0.08);
    final effectiveSelectedBorderColor =
        widget.selectedBorderColor ?? widget.color;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: widget.animationDuration,
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: widget.isSelected ? widget.color : effectiveBackgroundColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          border: Border.all(
            color: widget.isSelected
                ? effectiveSelectedBorderColor
                : widget.color.withOpacity(0.2),
            width: widget.isSelected ? widget.borderWidth : 1,
          ),
          boxShadow: widget.isSelected && !_isPressed && !reduceMotion
              ? [
                  BoxShadow(
                    color: widget.color.withOpacity(0.16),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(widget.borderRadius),
            splashColor: widget.color.withOpacity(0.2),
            highlightColor: widget.color.withOpacity(0.1),
            child: Padding(
              padding: widget.padding ??
                  const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceLg,
                    vertical: AppTheme.spaceSm + AppTheme.spaceXs,
                  ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.showIcon &&
                      widget.iconPosition == IconPosition.left) ...[
                    Icon(
                      widget.icon,
                      color: widget.isSelected ? Colors.white : widget.color,
                      size: widget.iconSize,
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    widget.label,
                    style: widget.labelStyle ??
                        theme.textTheme.bodyMedium?.copyWith(
                          color: widget.isSelected
                              ? Colors.white
                              : theme.colorScheme.onSurface,
                          fontWeight: widget.isSelected
                              ? FontWeight.w600
                              : FontWeight.normal,
                        ),
                  ),
                  if (widget.showIcon &&
                      widget.iconPosition == IconPosition.right) ...[
                    const SizedBox(width: 8),
                    Icon(
                      widget.icon,
                      color: widget.isSelected ? Colors.white : widget.color,
                      size: widget.iconSize,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ).animate().fadeIn(
            duration: Duration(milliseconds: reduceMotion ? 0 : 200),
          ),
    );
  }
}

/// Position enum for icon placement in category chip
enum IconPosition {
  /// Icon appears to the left of the label
  left,

  /// Icon appears to the right of the label
  right,
}

/// A circular category chip variant.
///
/// Perfect for grid layouts or compact category selection.
///
/// Example usage:
/// ```dart
/// CategoryChipCircle(
///   icon: Icons.shopping_cart,
///   color: Colors.purple,
///   isSelected: true,
///   onTap: () => print('Shopping selected'),
/// )
/// ```
class CategoryChipCircle extends StatefulWidget {
  /// Icon representing the category
  final IconData icon;

  /// Optional label (shown below icon)
  final String? label;

  /// Primary color for the category
  final Color color;

  /// Callback when the chip is tapped
  final VoidCallback? onTap;

  /// Whether the chip is currently selected
  final bool isSelected;

  /// Size of the circular chip
  final double size;

  /// Icon size
  final double iconSize;

  /// Label text style
  final TextStyle? labelStyle;

  /// Animation duration for selection
  final Duration animationDuration;

  /// Border color when selected
  final Color? selectedBorderColor;

  /// Border width
  final double borderWidth;

  const CategoryChipCircle({
    super.key,
    required this.icon,
    this.label,
    required this.color,
    this.onTap,
    this.isSelected = false,
    this.size = 60,
    this.iconSize = 24,
    this.labelStyle,
    this.animationDuration = const Duration(milliseconds: 200),
    this.selectedBorderColor,
    this.borderWidth = 2,
  });

  @override
  State<CategoryChipCircle> createState() => _CategoryChipCircleState();
}

class _CategoryChipCircleState extends State<CategoryChipCircle> {
  bool _isPressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap != null) {
      setState(() => _isPressed = true);
    }
  }

  void _handleTapUp(TapUpDetails details) {
    setState(() => _isPressed = false);
  }

  void _handleTapCancel() {
    setState(() => _isPressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final reduceMotion = useReducedMotion(context);
    final effectiveSelectedBorderColor =
        widget.selectedBorderColor ?? widget.color;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: widget.animationDuration,
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(
              color:
                  widget.isSelected ? widget.color : theme.colorScheme.surface,
              shape: BoxShape.circle,
              border: widget.isSelected
                  ? Border.all(
                      color: effectiveSelectedBorderColor,
                      width: widget.borderWidth,
                    )
                  : Border.all(
                      color: widget.color.withOpacity(0.3),
                      width: 1,
                    ),
              boxShadow: widget.isSelected && !_isPressed && !reduceMotion
                  ? [
                      BoxShadow(
                        color: widget.color.withOpacity(0.16),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: widget.onTap,
                borderRadius: BorderRadius.circular(widget.size / 2),
                splashColor: widget.color.withOpacity(0.2),
                highlightColor: widget.color.withOpacity(0.1),
                child: Icon(
                  widget.icon,
                  color: widget.isSelected ? Colors.white : widget.color,
                  size: widget.iconSize,
                ),
              ),
            ),
          ).animate().fadeIn(
                duration: Duration(milliseconds: reduceMotion ? 0 : 200),
              ),
          if (widget.label != null) ...[
            const SizedBox(height: 8),
            Text(
              widget.label!,
              style: widget.labelStyle ??
                  theme.textTheme.bodySmall?.copyWith(
                    color: widget.isSelected
                        ? widget.color
                        : theme.colorScheme.onSurface,
                    fontWeight:
                        widget.isSelected ? FontWeight.w600 : FontWeight.normal,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A scrollable category chip list widget.
///
/// Perfect for filtering or category selection in horizontal layouts.
///
/// Example usage:
/// ```dart
/// CategoryChipList(
///   categories: [
///     CategoryData(icon: Icons.food_bank, label: 'Food', color: Colors.orange),
///     CategoryData(icon: Icons.shopping_cart, label: 'Shopping', color: Colors.purple),
///   ],
///   onCategorySelected: (index) => print('Selected: $index'),
/// )
/// ```
class CategoryChipList extends StatelessWidget {
  /// List of category data
  final List<CategoryData> categories;

  /// Callback when a category is selected
  final Function(int index)? onCategorySelected;

  /// Currently selected category index
  final int selectedIndex;

  /// Height of the chip list
  final double? height;

  /// Padding around the list
  final EdgeInsetsGeometry? padding;

  /// Spacing between chips
  final double spacing;

  /// Whether chips are circular
  final bool circularChips;

  const CategoryChipList({
    super.key,
    required this.categories,
    this.onCategorySelected,
    this.selectedIndex = 0,
    this.height,
    this.padding,
    this.spacing = 8,
    this.circularChips = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: ListView.builder(
        padding: padding ?? const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final category = categories[index];
          final isSelected = index == selectedIndex;

          if (circularChips) {
            return Padding(
              padding: EdgeInsets.only(right: spacing),
              child: CategoryChipCircle(
                icon: category.icon,
                label: category.label,
                color: category.color,
                isSelected: isSelected,
                onTap: () => onCategorySelected?.call(index),
              ),
            );
          }

          return Padding(
            padding: EdgeInsets.only(right: spacing),
            child: CategoryChip(
              icon: category.icon,
              label: category.label,
              color: category.color,
              isSelected: isSelected,
              onTap: () => onCategorySelected?.call(index),
            ),
          );
        },
      ),
    );
  }
}

/// Data class for category information
class CategoryData {
  /// Icon for the category
  final IconData icon;

  /// Label for the category
  final String label;

  /// Color for the category
  final Color color;

  const CategoryData({
    required this.icon,
    required this.label,
    required this.color,
  });
}
