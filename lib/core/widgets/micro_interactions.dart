import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

/// Ripple effect widget
class RippleEffect extends StatefulWidget {
  final Widget child;
  final Color? rippleColor;
  final bool enableHapticFeedback;

  const RippleEffect({
    super.key,
    required this.child,
    this.rippleColor,
    this.enableHapticFeedback = false,
  });

  @override
  State<RippleEffect> createState() => _RippleEffectState();
}

class _RippleEffectState extends State<RippleEffect> {
  void _handleTap() {
    if (widget.enableHapticFeedback) {
      HapticFeedback.lightImpact();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _handleTap,
        splashColor: widget.rippleColor?.withOpacity(0.3) ??
            Theme.of(context).primaryColor.withOpacity(0.2),
        highlightColor: widget.rippleColor?.withOpacity(0.1) ??
            Theme.of(context).primaryColor.withOpacity(0.1),
        child: widget.child,
      ),
    );
  }
}

/// Animated press effect
class PressEffect extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double scaleDown;
  final Duration duration;
  final bool enableHapticFeedback;

  const PressEffect({
    super.key,
    required this.child,
    this.onPressed,
    this.scaleDown = 0.95,
    this.duration = const Duration(milliseconds: 100),
    this.enableHapticFeedback = false,
  });

  @override
  State<PressEffect> createState() => _PressEffectState();
}

class _PressEffectState extends State<PressEffect>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: widget.scaleDown).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails details) {
    if (widget.onPressed != null) {
      _controller.forward();
      if (widget.enableHapticFeedback) {
        HapticFeedback.lightImpact();
      }
    }
  }

  void _handleTapUp(TapUpDetails details) {
    if (widget.onPressed != null) {
      _controller.reverse();
      widget.onPressed?.call();
    }
  }

  void _handleTapCancel() {
    if (widget.onPressed != null) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapUp: _handleTapUp,
      onTapCancel: _handleTapCancel,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}

/// Success feedback animation
class SuccessFeedback extends StatefulWidget {
  final Widget child;
  final bool showCheckmark;
  final Duration animationDuration;

  const SuccessFeedback({
    super.key,
    required this.child,
    this.showCheckmark = false,
    this.animationDuration = const Duration(milliseconds: 600),
  });

  @override
  State<SuccessFeedback> createState() => _SuccessFeedbackState();
}

class _SuccessFeedbackState extends State<SuccessFeedback>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _showSuccess = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void triggerSuccess() {
    setState(() => _showSuccess = true);
    HapticFeedback.mediumImpact();
    _controller.forward().then((_) {
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() => _showSuccess = false);
          _controller.reset();
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showSuccess)
          Center(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Colors.white,
                size: 48,
              ),
            )
                .animate(controller: _controller)
                .scale(begin: const Offset(0, 0), end: const Offset(1, 1))
                .fadeIn()
                .then()
                .fadeOut(),
          ),
      ],
    );
  }
}

/// Error feedback animation
class ErrorFeedback extends StatefulWidget {
  final Widget child;
  final String errorMessage;
  final Duration errorDuration;

  const ErrorFeedback({
    super.key,
    required this.child,
    required this.errorMessage,
    this.errorDuration = const Duration(seconds: 3),
  });

  @override
  State<ErrorFeedback> createState() => _ErrorFeedbackState();
}

class _ErrorFeedbackState extends State<ErrorFeedback> {
  bool _showError = false;

  void showError() {
    setState(() => _showError = true);
    HapticFeedback.heavyImpact();
    Future.delayed(widget.errorDuration, () {
      if (mounted) {
        setState(() => _showError = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showError)
          Positioned(
            top: 10,
            left: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.95),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.errorMessage,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => setState(() => _showError = false),
                  ),
                ],
              ),
            ).animate().fadeIn().slideY(begin: -0.3, end: 0),
          ),
      ],
    );
  }
}

/// Loading overlay with animation
class LoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? loadingText;

  const LoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.loadingText,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator()
                      .animate()
                      .scale(begin: const Offset(0.5, 0.5), end: const Offset(1, 1))
                      .fadeIn(),
                  if (loadingText != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      loadingText!,
                      style: const TextStyle(color: Colors.white),
                    ).animate().fadeIn(delay: 200.ms),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Animated badge with counter
class AnimatedBadge extends StatefulWidget {
  final Widget child;
  final int count;
  final Color? badgeColor;
  final Color? textColor;

  const AnimatedBadge({
    super.key,
    required this.child,
    required this.count,
    this.badgeColor,
    this.textColor,
  });

  @override
  State<AnimatedBadge> createState() => _AnimatedBadgeState();
}

class _AnimatedBadgeState extends State<AnimatedBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  int _previousCount = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppTheme.normalAnimation,
    );
    _previousCount = widget.count;
  }

  @override
  void didUpdateWidget(AnimatedBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.count != _previousCount) {
      _previousCount = widget.count;
      _controller.forward().then((_) => _controller.reverse());
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final defaultBadgeColor = widget.badgeColor ?? theme.colorScheme.error;
    final defaultTextColor = widget.textColor ?? theme.colorScheme.onError;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        if (widget.count > 0)
          Positioned(
            right: -8,
            top: -8,
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) {
                return Transform.scale(
                  scale: 1.0 + (_controller.value * 0.2),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: defaultBadgeColor,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      widget.count > 99 ? '99+' : widget.count.toString(),
                      style: TextStyle(
                        color: defaultTextColor,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

/// Tooltip with animation
class AnimatedTooltip extends StatefulWidget {
  final Widget child;
  final String message;
  final Duration showDuration;
  final bool showAbove;

  const AnimatedTooltip({
    super.key,
    required this.child,
    required this.message,
    this.showDuration = const Duration(seconds: 2),
    this.showAbove = true,
  });

  @override
  State<AnimatedTooltip> createState() => _AnimatedTooltipState();
}

class _AnimatedTooltipState extends State<AnimatedTooltip> {
  bool _isVisible = false;

  void _showTooltip() {
    setState(() => _isVisible = true);
    Future.delayed(widget.showDuration, () {
      if (mounted) {
        setState(() => _isVisible = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: _showTooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          widget.child,
          if (_isVisible)
            Positioned(
              left: 0,
              right: 0,
              top: widget.showAbove ? -50 : null,
              bottom: !widget.showAbove ? -50 : null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black87,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  widget.message,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ).animate().fadeIn().slideY(
                    begin: widget.showAbove ? -0.3 : 0.3,
                    end: 0,
                  ),
            ),
        ],
      ),
    );
  }
}