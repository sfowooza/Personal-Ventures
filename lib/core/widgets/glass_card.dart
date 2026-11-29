import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../animations/animation_utils.dart';
import '../theme/app_theme.dart';

/// A glassmorphism card with blur backdrop, gradient border, and animated opacity.
///
/// This widget creates a beautiful glass-like effect with customizable properties.
/// It's perfect for modern UI designs that want to create depth and visual interest.
///
/// Example usage:
/// ```dart
/// GlassCard(
///   child: Text('Hello, Glass!'),
///   gradientColors: [Colors.blue, Colors.purple],
/// )
/// ```
class GlassCard extends StatefulWidget {
  /// The child widget to display inside the glass card
  final Widget child;

  /// Colors for the gradient border effect
  final List<Color> gradientColors;

  /// Opacity of the glass effect (0.0 to 1.0)
  final double opacity;

  /// Border radius of the card
  final double borderRadius;

  /// Blur intensity for the backdrop filter
  final double blurSigma;

  /// Optional width constraint
  final double? width;

  /// Optional height constraint
  final double? height;

  /// Padding around the child widget
  final EdgeInsetsGeometry? padding;

  /// Whether to show the gradient border
  final bool showBorder;

  /// Border width for the gradient border
  final double borderWidth;

  /// Animation duration for opacity transition
  final Duration animationDuration;

  const GlassCard({
    super.key,
    required this.child,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.opacity = 0.7,
    this.borderRadius = AppTheme.radiusMd,
    this.blurSigma = 10,
    this.width,
    this.height,
    this.padding,
    this.showBorder = true,
    this.borderWidth = 1,
    this.animationDuration = const Duration(milliseconds: 300),
  });

  @override
  State<GlassCard> createState() => _GlassCardState();
}

class _GlassCardState extends State<GlassCard> {
  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    return MouseRegion(
      onEnter: (_) => setState(() {}),
      onExit: (_) => setState(() {}),
      child: AnimatedContainer(
        duration: widget.animationDuration,
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            colors: [
              Colors.white.withOpacity(widget.opacity * 0.3),
              Colors.white.withOpacity(widget.opacity * 0.1),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: widget.showBorder
              ? Border.all(
                  color: widget.gradientColors.first.withOpacity(0.18),
                  width: widget.borderWidth,
                )
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          child: BackdropFilter(
            filter: ImageFilter.blur(
                sigmaX: widget.blurSigma, sigmaY: widget.blurSigma),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                gradient: LinearGradient(
                  colors: [
                    Colors.white.withOpacity(widget.opacity * 0.2),
                    Colors.white.withOpacity(widget.opacity * 0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding:
                  widget.padding ?? const EdgeInsets.all(AppTheme.cardPadding),
              child: reduceMotion
                  ? widget.child
                  : widget.child.animate().fade(
                        duration: widget.animationDuration,
                        curve: Curves.easeInOut,
                      ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A specialized glass card with a gradient border effect.
///
/// This version uses a stack-based approach to create a more pronounced
/// gradient border effect while maintaining the glassmorphism look.
class GlassCardWithGradientBorder extends StatelessWidget {
  /// The child widget to display inside the glass card
  final Widget child;

  /// Colors for the gradient border
  final List<Color> gradientColors;

  /// Opacity of the glass effect (0.0 to 1.0)
  final double opacity;

  /// Border radius of the card
  final double borderRadius;

  /// Blur intensity for the backdrop filter
  final double blurSigma;

  /// Optional width constraint
  final double? width;

  /// Optional height constraint
  final double? height;

  /// Padding around the child widget
  final EdgeInsetsGeometry? padding;

  /// Animation duration for opacity transition
  final Duration animationDuration;

  const GlassCardWithGradientBorder({
    super.key,
    required this.child,
    this.gradientColors = const [
      Color(0xFF60A5FA),
      Color(0xFFA78BFA),
    ],
    this.opacity = 0.7,
    this.borderRadius = AppTheme.radiusMd,
    this.blurSigma = 10,
    this.width,
    this.height,
    this.padding,
    this.animationDuration = const Duration(milliseconds: 300),
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = useReducedMotion(context);
    final gradient = LinearGradient(
      colors: gradientColors,
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          // Gradient border layer
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius),
              gradient: gradient,
            ),
          ),
          // Inner glass card
          Container(
            margin: const EdgeInsets.all(1),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(borderRadius - 1),
              color: Colors.white.withOpacity(opacity * 0.2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(borderRadius - 1),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
                child: Container(
                  padding: padding ?? const EdgeInsets.all(16),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ).animate().fade(
            duration: reduceMotion ? Duration.zero : animationDuration,
            curve: Curves.easeInOut,
          ),
    );
  }
}
