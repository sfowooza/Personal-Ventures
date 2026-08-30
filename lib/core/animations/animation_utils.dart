import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// ─────────────────────────────────────────────────────────────
/// Centralized, reusable animation utilities for the Ventures app.
///
/// Every widget respects [MediaQuery.disableAnimations] (reduceMotion)
/// so the app stays accessible.
/// ─────────────────────────────────────────────────────────────

/// Default duration used across all animation utilities when not specified.
const Duration kDefaultAnimDuration = Duration(milliseconds: 300);

/// Default curve used across all animation utilities.
const Curve kDefaultAnimCurve = Curves.easeOutCubic;

/// Ventures theme colors for animation highlights.
const Color kVenturesPrimary = Color(0xFF1B17FF);
const Color kVenturesSecondary = Color(0xFF6C68FF);

/// Whether the user has enabled "reduce motion" at the OS level.
/// Call this inside build() or initState() to branch animation logic.
bool useReducedMotion(BuildContext context) {
  return MediaQuery.of(context).disableAnimations;
}

// ─────────────────────────────────────────────────────────────
// 1. SlideFadeTransition — slide + fade combo
// ─────────────────────────────────────────────────────────────

/// A widget that combines slide and fade entrance animations.
///
/// Wraps [child] so it slides in from [beginOffset] while fading from
/// transparent to opaque. Useful for content appearing on screen load.
///
/// ```dart
/// SlideFadeTransition(
///   beginOffset: Offset(0, 0.15),
///   child: MyCard(),
/// )
/// ```
class SlideFadeTransition extends StatefulWidget {
  /// Child widget to animate.
  final Widget child;

  /// Starting offset for the slide. Default: slides up from 15% below.
  final Offset beginOffset;

  /// Duration of the combined animation.
  final Duration duration;

  /// Curve applied to both slide and fade.
  final Curve curve;

  /// Delay before the animation starts.
  final Duration delay;

  /// Whether the animation is enabled. Set to false to disable entirely.
  final bool enabled;

  const SlideFadeTransition({
    super.key,
    required this.child,
    this.beginOffset = const Offset(0, 0.15),
    this.duration = kDefaultAnimDuration,
    this.curve = kDefaultAnimCurve,
    this.delay = Duration.zero,
    this.enabled = true,
  });

  @override
  State<SlideFadeTransition> createState() => _SlideFadeTransitionState();
}

class _SlideFadeTransitionState extends State<SlideFadeTransition>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnim;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );

    final curved = CurvedAnimation(parent: _controller, curve: widget.curve);

    _slideAnim = Tween<Offset>(
      begin: widget.beginOffset,
      end: Offset.zero,
    ).animate(curved);

    _fadeAnim = Tween<double>(begin: 0.0, end: 1.0).animate(curved);

    if (widget.enabled) {
      Future.delayed(widget.delay, () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(SlideFadeTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      if (widget.enabled) {
        _controller.forward();
      } else {
        _controller.value = 1.0;
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || useReducedMotion(context)) {
      return widget.child;
    }
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.translate(
          offset: _slideAnim.value,
          child: Opacity(
            opacity: _fadeAnim.value,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 2. ScaleTapAnimation — press scale effect
// ─────────────────────────────────────────────────────────────

/// Wraps a child in a press-to-scale animation.
///
/// When the user presses down, the child scales to [scaleDown] (default 0.96).
/// On release, it springs back and optionally calls [onTap].
///
/// ```dart
/// ScaleTapAnimation(
///   onTap: () => print('tapped'),
///   child: MyButton(),
/// )
/// ```
class ScaleTapAnimation extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scaleDown;
  final Duration duration;
  final bool enableHaptic;
  final bool enabled;

  const ScaleTapAnimation({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scaleDown = 0.96,
    this.duration = const Duration(milliseconds: 150),
    this.enableHaptic = false,
    this.enabled = true,
  });

  @override
  State<ScaleTapAnimation> createState() => _ScaleTapAnimationState();
}

class _ScaleTapAnimationState extends State<ScaleTapAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _scaleAnim = Tween<double>(
      begin: 1.0,
      end: widget.scaleDown,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (widget.onTap != null && widget.enabled) {
      _controller.forward();
      if (widget.enableHaptic) HapticFeedback.lightImpact();
    }
  }

  void _onTapUp(TapUpDetails _) {
    if (widget.onTap != null && widget.enabled) {
      _controller.reverse();
      widget.onTap?.call();
    }
  }

  void _onTapCancel() {
    _controller.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || useReducedMotion(context)) {
      return widget.child;
    }
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onLongPress: widget.onLongPress,
      behavior: HitTestBehavior.opaque,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: widget.child,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 3. ShimmerLoading — skeleton loading placeholder
// ─────────────────────────────────────────────────────────────

/// A shimmer skeleton placeholder that pulses between two shades.
///
/// Used when content is loading. Respects reduceMotion by showing a
/// static grey placeholder instead.
///
/// ```dart
/// ShimmerSkeleton(
///   width: 200,
///   height: 16,
///   borderRadius: BorderRadius.circular(8),
/// )
/// ```
class ShimmerSkeleton extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final Color? baseColor;
  final Color? highlightColor;

  const ShimmerSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.baseColor,
    this.highlightColor,
  });

  @override
  State<ShimmerSkeleton> createState() => _ShimmerSkeletonState();
}

class _ShimmerSkeletonState extends State<ShimmerSkeleton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final baseColor =
        widget.baseColor ?? theme.colorScheme.surfaceContainerHighest;
    final highlightColor =
        widget.highlightColor ?? theme.colorScheme.surface;

    if (useReducedMotion(context)) {
      return _staticBox(baseColor);
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        // Create a custom shimmer gradient that sweeps across
        final dx = _controller.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius:
                widget.borderRadius ?? BorderRadius.circular(8),
            gradient: LinearGradient(
              begin: Alignment(-1.0 + 2.0 * dx, 0),
              end: Alignment(-0.5 + 2.0 * dx, 0),
              colors: [
                baseColor,
                highlightColor,
                baseColor,
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        );
      },
    );
  }

  Widget _staticBox(Color color) {
    return Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: widget.borderRadius ?? BorderRadius.circular(8),
      ),
    );
  }
}

/// Pre-built skeleton card layout for dashboard loading states.
class SkeletonDashboardCard extends StatelessWidget {
  const SkeletonDashboardCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerSkeleton(width: 120, height: 14),
          SizedBox(height: 12),
          ShimmerSkeleton(width: 180, height: 28),
          SizedBox(height: 8),
          ShimmerSkeleton(width: 100, height: 12),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 4. StaggeredListItem — animated list item with stagger delay
// ─────────────────────────────────────────────────────────────

/// A wrapper that applies a staggered fade+slide entrance animation
/// based on its [index] in a list.
///
/// ```dart
/// ListView.builder(
///   itemBuilder: (ctx, i) => StaggeredListItem(
///     index: i,
///     child: ListTile(title: Text('Item $i')),
///   ),
/// )
/// ```
class StaggeredListItem extends StatelessWidget {
  /// Index of this item in the list (0-based).
  final int index;

  /// The widget to animate in.
  final Widget child;

  /// Delay between each item's entrance. Default 60ms.
  final Duration staggerDelay;

  /// Duration of each item's fade+slide.
  final Duration animDuration;

  /// Vertical slide distance. Default 0.15 (15% of height).
  final double slideDistance;

  /// Whether animation is enabled.
  final bool enabled;

  const StaggeredListItem({
    super.key,
    required this.index,
    required this.child,
    this.staggerDelay = const Duration(milliseconds: 60),
    this.animDuration = kDefaultAnimDuration,
    this.slideDistance = 0.15,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled || useReducedMotion(context)) {
      return child;
    }

    final delay = staggerDelay * index;

    return child
        .animate(delay: delay)
        .fadeIn(
          duration: animDuration,
          curve: kDefaultAnimCurve,
        )
        .slideY(
          begin: slideDistance,
          end: 0,
          duration: animDuration,
          curve: kDefaultAnimCurve,
        );
  }
}

// ─────────────────────────────────────────────────────────────
// 5. AnimatedCounter — number counting animation
// ─────────────────────────────────────────────────────────────

/// Animates a numeric value from 0 (or previous value) to [targetValue].
///
/// Supports currency formatting and custom prefix/suffix.
///
/// ```dart
/// AnimatedCountWidget(
///   targetValue: 12500.00,
///   prefix: '\$',
///   decimalPlaces: 2,
///   style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
/// )
/// ```
class AnimatedCountWidget extends StatefulWidget {
  /// The value to count up to.
  final double targetValue;

  /// Text prefix (e.g. '$').
  final String? prefix;

  /// Text suffix (e.g. ' USD').
  final String? suffix;

  /// Number of decimal places.
  final int decimalPlaces;

  /// Animation duration.
  final Duration duration;

  /// Text style for the counter text.
  final TextStyle? style;

  /// Color to animate to (starts transparent/dim, ends at this color).
  final Color? targetColor;

  /// Whether to format with thousand separators.
  final bool useCommas;

  const AnimatedCountWidget({
    super.key,
    required this.targetValue,
    this.prefix,
    this.suffix,
    this.decimalPlaces = 0,
    this.duration = const Duration(milliseconds: 400),
    this.style,
    this.targetColor,
    this.useCommas = true,
  });

  @override
  State<AnimatedCountWidget> createState() => _AnimatedCountWidgetState();
}

class _AnimatedCountWidgetState extends State<AnimatedCountWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _anim;
  double _displayValue = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _anim = CurvedAnimation(parent: _controller, curve: kDefaultAnimCurve);

    _controller.addListener(() {
      setState(() {
        _displayValue = widget.targetValue * _anim.value;
      });
    });

    _controller.forward();
  }

  @override
  void didUpdateWidget(AnimatedCountWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetValue != widget.targetValue) {
      _controller.reset();
      _displayValue = 0.0;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatNumber(double value) {
    final fixed = value.toStringAsFixed(widget.decimalPlaces);
    if (!widget.useCommas) return fixed;

    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts.length > 1 ? '.${parts[1]}' : '';

    final buffer = StringBuffer();
    final chars = intPart.split('').reversed.toList();
    for (var i = 0; i < chars.length; i++) {
      if (i > 0 && i % 3 == 0) buffer.write(',');
      buffer.write(chars[i]);
    }
    return buffer.toString().split('').reversed.join() + decPart;
  }

  @override
  Widget build(BuildContext context) {
    if (useReducedMotion(context)) {
      return Text(
        '${widget.prefix ?? ''}${_formatNumber(widget.targetValue)}${widget.suffix ?? ''}',
        style: widget.style,
      );
    }

    final display =
        '${widget.prefix ?? ''}${_formatNumber(_displayValue)}${widget.suffix ?? ''}';

    final effectiveStyle = widget.style ?? Theme.of(context).textTheme.displaySmall;
    final color = widget.targetColor != null
        ? Color.lerp(Colors.transparent, widget.targetColor, _anim.value)
        : effectiveStyle?.color;

    return Text(
      display,
      style: effectiveStyle?.copyWith(color: color),
    );
  }
}

// ─────────────────────────────────────────────────────────────
// 6. PulseGlow — attention-drawing glow effect
// ─────────────────────────────────────────────────────────────

/// Wraps a child with a repeating subtle pulse + glow effect.
///
/// Useful for drawing attention to CTAs or new badges.
/// Respects reduceMotion by rendering the child statically.
///
/// ```dart
/// PulseGlow(
///   glowColor: AppColors.primary,
///   child: Icon(Icons.notifications_active),
/// )
/// ```
class PulseGlow extends StatefulWidget {
  /// Child widget to wrap.
  final Widget child;

  /// Color of the glow ring. Default: Ventures primary.
  final Color glowColor;

  /// Maximum glow spread (blur radius).
  final double maxBlurRadius;

  /// Maximum scale during pulse.
  final double maxScale;

  /// Duration of one full pulse cycle.
  final Duration pulseDuration;

  /// Whether the effect is enabled.
  final bool enabled;

  const PulseGlow({
    super.key,
    required this.child,
    this.glowColor = kVenturesPrimary,
    this.maxBlurRadius = 12.0,
    this.maxScale = 1.04,
    this.pulseDuration = const Duration(milliseconds: 1200),
    this.enabled = true,
  });

  @override
  State<PulseGlow> createState() => _PulseGlowState();
}

class _PulseGlowState extends State<PulseGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.pulseDuration,
    );
    if (widget.enabled) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(PulseGlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      if (widget.enabled) {
        _controller.repeat(reverse: true);
      } else {
        _controller.stop();
        _controller.reset();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || useReducedMotion(context)) {
      return widget.child;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final glowIntensity = _controller.value;
        final scale = 1.0 + (widget.maxScale - 1.0) * glowIntensity;
        final blurRadius = widget.maxBlurRadius * glowIntensity;

        return Transform.scale(
          scale: scale,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: widget.glowColor.withValues(alpha: 0.3 * glowIntensity),
                  blurRadius: blurRadius,
                  spreadRadius: blurRadius * 0.3,
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

// ─────────────────────────────────────────────────────────────
// Convenience builder: staggered list from children
// ─────────────────────────────────────────────────────────────

/// Applies staggered entrance animations to a list of children.
///
/// ```dart
/// StaggeredAnimationList(
///   children: [card1, card2, card3],
///   staggerDelay: Duration(milliseconds: 80),
/// )
/// ```
class StaggeredAnimationList extends StatelessWidget {
  final List<Widget> children;
  final Duration staggerDelay;
  final Duration animDuration;
  final double slideDistance;
  final Axis direction;
  final bool enabled;

  const StaggeredAnimationList({
    super.key,
    required this.children,
    this.staggerDelay = const Duration(milliseconds: 60),
    this.animDuration = kDefaultAnimDuration,
    this.slideDistance = 0.15,
    this.direction = Axis.vertical,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!enabled || useReducedMotion(context)) {
      return direction == Axis.vertical
          ? Column(children: children)
          : Row(children: children);
    }

    final isVertical = direction == Axis.vertical;
    final items = children.asMap().entries.map((entry) {
      final delay = staggerDelay * entry.key;
      return entry.value
          .animate(delay: delay)
          .fadeIn(duration: animDuration, curve: kDefaultAnimCurve)
          .slideY(
            begin: isVertical ? slideDistance : 0,
            end: 0,
            duration: animDuration,
            curve: kDefaultAnimCurve,
          )
          .slideX(
            begin: isVertical ? 0 : slideDistance,
            end: 0,
            duration: animDuration,
            curve: kDefaultAnimCurve,
          );
    }).toList();

    return isVertical ? Column(children: items) : Row(children: items);
  }
}
