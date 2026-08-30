import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../theme/app_theme.dart';

/// Helper class for common animations
class AnimationHelpers {
  /// Staggered fade in animation for lists
  static Widget staggeredFadeIn(Widget child, {int index = 0, double delay = 50}) {
    return child
        .animate(delay: (index * delay).milliseconds)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve);
  }

  /// Staggered slide in from left
  static Widget staggeredSlideInLeft(Widget child, {int index = 0, double delay = 50}) {
    return child
        .animate(delay: (index * delay).milliseconds)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideX(begin: -0.2, end: 0, curve: AppTheme.easeOutCurve);
  }

  /// Staggered slide in from right
  static Widget staggeredSlideInRight(Widget child, {int index = 0, double delay = 50}) {
    return child
        .animate(delay: (index * delay).milliseconds)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideX(begin: 0.2, end: 0, curve: AppTheme.easeOutCurve);
  }

  /// Scale and fade animation
  static Widget scaleFade(Widget child, {Duration? delay}) {
    return child
        .animate(delay: delay)
        .fadeIn(duration: AppTheme.normalAnimation)
        .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.0, 1.0));
  }

  /// Shimmer effect
  static Widget shimmer(Widget child) {
    return child
        .animate(onPlay: (controller) => controller.repeat(reverse: true))
        .shimmer(duration: 2000.ms, color: Colors.white.withOpacity(0.3));
  }

  /// Pulse effect
  static Widget pulse(Widget child) {
    return child
        .animate(onPlay: (controller) => controller.repeat())
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.05, 1.05),
          duration: 1000.ms,
          curve: Curves.easeInOut,
        );
  }

  /// Bounce effect
  static Widget bounce(Widget child) {
    return child
        .animate()
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.1, 1.1),
          duration: 150.ms,
          curve: Curves.easeOut,
        )
        .then()
        .scale(
          begin: const Offset(1.1, 1.1),
          end: const Offset(1.0, 1.0),
          duration: 150.ms,
          curve: Curves.bounceOut,
        );
  }

  /// Rotation animation
  static Widget rotate(Widget child, {double turns = 0.5, Duration? duration}) {
    return child
        .animate()
        .rotate(begin: 0, end: turns, duration: duration ?? AppTheme.normalAnimation);
  }

  /// Slide up and fade
  static Widget slideUpFade(Widget child, {Duration? delay}) {
    return child
        .animate(delay: delay)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.3, end: 0, curve: AppTheme.easeOutCurve);
  }

  /// Complex entrance animation
  static Widget complexEntrance(Widget child, {Duration? delay}) {
    return child
        .animate(delay: delay)
        .fadeIn(duration: AppTheme.normalAnimation)
        .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.0, 1.0))
        .slideY(begin: 0.3, end: 0, curve: AppTheme.easeOutCurve);
  }

  /// Text typing effect
  static Widget typingText(String text, {TextStyle? style, Duration? delay}) {
    return Text(
      text,
      style: style,
    ).animate(delay: delay).fadeIn(duration: AppTheme.slowAnimation);
  }

  /// Sequential animation for multiple children
  static List<Widget> sequentialAnimations(List<Widget> children, {double delay = 100}) {
    return children.asMap().entries.map((entry) {
      return entry.value
          .animate(delay: (entry.key * delay).milliseconds)
          .fadeIn(duration: AppTheme.normalAnimation)
          .slideY(begin: 0.2, end: 0);
    }).toList();
  }

  /// Elastic entrance
  static Widget elasticEntrance(Widget child, {Duration? delay}) {
    return child
        .animate(delay: delay)
        .fadeIn(duration: AppTheme.normalAnimation)
        .scale(
          begin: const Offset(0.0, 0.0),
          end: const Offset(1.0, 1.0),
          curve: Curves.elasticOut,
          duration: AppTheme.slowAnimation,
        );
  }

  /// Wave effect for cards
  static Widget waveEffect(Widget child, {int index = 0, double delay = 80}) {
    return child
        .animate(delay: (index * delay).milliseconds)
        .fadeIn(duration: AppTheme.normalAnimation)
        .slideY(begin: 0.4, end: 0)
        .then()
        .shimmer(duration: 1500.ms, color: Colors.white.withOpacity(0.2));
  }

  /// Card hover effect simulation
  static Widget cardHover(Widget child) {
    return child
        .animate()
        .scale(
          begin: const Offset(1.0, 1.0),
          end: const Offset(1.02, 1.02),
          duration: AppTheme.fastAnimation,
          curve: Curves.easeOut,
        )
        .then()
        .scale(
          begin: const Offset(1.02, 1.02),
          end: const Offset(1.0, 1.0),
          duration: AppTheme.fastAnimation,
          curve: Curves.easeIn,
        );
  }

  /// Success animation
  static Widget successAnimation(Widget child) {
    return child
        .animate()
        .scale(
          begin: const Offset(0.0, 0.0),
          end: const Offset(1.2, 1.2),
          duration: 300.ms,
          curve: Curves.elasticOut,
        )
        .then()
        .scale(
          begin: const Offset(1.2, 1.2),
          end: const Offset(1.0, 1.0),
          duration: 200.ms,
          curve: Curves.easeOut,
        );
  }

  /// Error shake animation
  static Widget errorShake(Widget child) {
    return child
        .animate()
        .shake(
          hz: 4,
          curve: Curves.easeInOut,
          duration: 500.ms,
        )
        .then()
        .fadeIn(duration: 200.ms);
  }

  /// Loading placeholder animation
  static Widget loadingPlaceholder(Widget child) {
    return child
        .animate(onPlay: (controller) => controller.repeat())
        .fadeIn(duration: 800.ms)
        .then()
        .fadeOut(duration: 800.ms);
  }

  /// Progress animation
  static Widget progressAnimation(Widget child) {
    return child
        .animate(onPlay: (controller) => controller.repeat())
        .fadeIn(duration: 1000.ms)
        .then()
        .fadeOut(duration: 1000.ms);
  }
}

/// Extension methods for Widget to easily apply animations
extension WidgetAnimationExtension on Widget {
  /// Apply staggered fade in animation
  Widget fadeInStaggered({int index = 0, double delay = 50}) {
    return AnimationHelpers.staggeredFadeIn(this, index: index, delay: delay);
  }

  /// Apply scale and fade animation
  Widget scaleFade({Duration? delay}) {
    return AnimationHelpers.scaleFade(this, delay: delay);
  }

  /// Apply slide up and fade animation
  Widget slideUpFade({Duration? delay}) {
    return AnimationHelpers.slideUpFade(this, delay: delay);
  }

  /// Apply complex entrance animation
  Widget complexEntrance({Duration? delay}) {
    return AnimationHelpers.complexEntrance(this, delay: delay);
  }

  /// Apply wave effect
  Widget waveEffect({int index = 0, double delay = 80}) {
    return AnimationHelpers.waveEffect(this, index: index, delay: delay);
  }

  /// Apply bounce effect
  Widget bounce() {
    return AnimationHelpers.bounce(this);
  }

  /// Apply pulse effect
  Widget pulse() {
    return AnimationHelpers.pulse(this);
  }

  /// Apply shimmer effect
  Widget shimmer() {
    return AnimationHelpers.shimmer(this);
  }

  /// Apply elastic entrance
  Widget elasticEntrance({Duration? delay}) {
    return AnimationHelpers.elasticEntrance(this, delay: delay);
  }

  /// Apply success animation
  Widget successAnimation() {
    return AnimationHelpers.successAnimation(this);
  }

  /// Apply error shake animation
  Widget errorShake() {
    return AnimationHelpers.errorShake(this);
  }
}