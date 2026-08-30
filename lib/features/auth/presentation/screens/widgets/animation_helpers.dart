import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Animated page transitions for smooth onboarding experience
class AnimatedPageTransition extends StatelessWidget {
  final Widget child;
  final bool isEntering;

  const AnimatedPageTransition({
    super.key,
    required this.child,
    this.isEntering = true,
  });

  @override
  Widget build(BuildContext context) {
    if (isEntering) {
      return child
          .animate()
          .fadeIn(duration: 400.ms)
          .slideX(begin: 0.1, end: 0, curve: Curves.easeOut);
    } else {
      return child
          .animate()
          .fadeOut(duration: 300.ms)
          .slideX(begin: 0, end: -0.1, curve: Curves.easeIn);
    }
  }
}

/// Floating background particles for dynamic onboarding experience
class FloatingParticles extends StatelessWidget {
  final Color color;
  final int particleCount;

  const FloatingParticles({
    super.key,
    required this.color,
    this.particleCount = 8,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 300,
      child: Stack(
        children: List.generate(particleCount, (index) {
          final randomX = (index * 50.0) % 300;
          final randomY = (index * 40.0) % 250;
          final randomSize = 4.0 + (index % 3) * 2.0;

          return Positioned(
            left: randomX,
            top: randomY,
            child: Container(
              width: randomSize,
              height: randomSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withOpacity(0.3),
              ),
            ),
          ).animate(delay: Duration(milliseconds: index * 200))
              .fadeIn(duration: 800.ms)
              .moveY(
                begin: 0,
                end: -20.0 - (index % 5) * 5.0,
                duration: Duration(milliseconds: 2000 + index * 200),
                curve: Curves.easeInOut,
              )
              .moveX(
                begin: 0,
                end: (index % 2 == 0) ? 10.0 : -10.0,
                duration: Duration(milliseconds: 2500 + index * 200),
                curve: Curves.easeInOut,
              )
              .then()
              .moveY(
                begin: -20.0 - (index % 5) * 5.0,
                end: 0,
                duration: Duration(milliseconds: 2000 + index * 200),
                curve: Curves.easeInOut,
              )
              .moveX(
                begin: (index % 2 == 0) ? 10.0 : -10.0,
                end: 0,
                duration: Duration(milliseconds: 2500 + index * 200),
                curve: Curves.easeInOut,
              );
        }),
      ),
    );
  }
}

/// Typewriter text animation effect
class TypewriterText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration speed;
  final bool repeat;

  const TypewriterText({
    super.key,
    required this.text,
    this.style,
    this.speed = const Duration(milliseconds: 50),
    this.repeat = false,
  });

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText> {
  String _displayedText = '';
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  @override
  void dispose() {
    super.dispose();
  }

  void _startTyping() async {
    while (mounted) {
      _currentIndex = 0;
      _displayedText = '';

      while (_currentIndex < widget.text.length && mounted) {
        setState(() {
          _displayedText = widget.text.substring(0, _currentIndex + 1);
        });
        _currentIndex++;
        await Future.delayed(widget.speed);
      }

      if (!widget.repeat || !mounted) break;

      // Pause before repeating
      await Future.delayed(const Duration(seconds: 2));

      // Clear text
      while (_currentIndex > 0 && mounted) {
        setState(() {
          _displayedText = widget.text.substring(0, _currentIndex - 1);
        });
        _currentIndex--;
        await Future.delayed(const Duration(milliseconds: 30));
      }

      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Text(
      _displayedText,
      style: widget.style,
    );
  }
}

/// Pulse animation container
class PulseContainer extends StatelessWidget {
  final Widget child;
  final Color pulseColor;
  final double minScale;
  final double maxScale;
  final Duration duration;

  const PulseContainer({
    super.key,
    required this.child,
    required this.pulseColor,
    this.minScale = 0.95,
    this.maxScale = 1.05,
    this.duration = const Duration(milliseconds: 1500),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: pulseColor.withOpacity(0.3),
            blurRadius: 20,
            spreadRadius: 2,
          ),
        ],
      ),
      child: child,
    ).animate()
        .scale(
          duration: duration,
          curve: Curves.easeInOut,
          begin: Offset(minScale, minScale),
          end: Offset(maxScale, maxScale),
        )
        .then()
        .shimmer(duration: duration, color: pulseColor.withOpacity(0.2))
        .then()
        .scale(
          duration: duration,
          curve: Curves.easeInOut,
          begin: Offset(maxScale, maxScale),
          end: Offset(minScale, minScale),
        );
  }
}

/// Slide-in card animation
class SlideInCard extends StatelessWidget {
  final Widget child;
  final int index;
  final Duration delay;
  final Axis slideAxis;

  const SlideInCard({
    super.key,
    required this.child,
    required this.index,
    this.delay = const Duration(milliseconds: 100),
    this.slideAxis = Axis.vertical,
  });

  @override
  Widget build(BuildContext context) {
    final slideDelay = delay * index;

    return child.animate()
        .fadeIn(duration: 600.ms, delay: slideDelay)
        .then()
        .slideY(
          begin: 0.3,
          end: 0,
          duration: 600.ms,
          delay: slideDelay,
          curve: Curves.easeOut,
        );
  }
}

/// Bounce animation for call-to-action elements
class BounceAnimation extends StatelessWidget {
  final Widget child;
  final Duration duration;

  const BounceAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 600),
  });

  @override
  Widget build(BuildContext context) {
    return child.animate()
        .moveY(
          begin: 0,
          end: -10.0,
          duration: duration,
          curve: Curves.easeInOut,
        )
        .then()
        .moveY(
          begin: -10.0,
          end: 0,
          duration: duration,
          curve: Curves.easeInOut,
        );
  }
}

/// Gradient text widget for emphasis
class GradientText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  final List<Color> colors;

  const GradientText({
    super.key,
    required this.text,
    this.style,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (bounds) => LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(bounds),
      child: Text(
        text,
        style: (style ?? const TextStyle()).copyWith(
          color: Colors.white,
        ),
      ),
    );
  }
}

/// Staggered animation list for feature highlights
class StaggeredAnimationList extends StatelessWidget {
  final List<Widget> children;
  final Duration staggerDelay;

  const StaggeredAnimationList({
    super.key,
    required this.children,
    this.staggerDelay = const Duration(milliseconds: 100),
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: children.asMap().entries.map((entry) {
        final index = entry.key;
        final child = entry.value;

        return child.animate()
            .fadeIn(duration: 500.ms, delay: staggerDelay * index)
            .slideY(
              begin: 0.2,
              end: 0,
              duration: 500.ms,
              delay: staggerDelay * index,
              curve: Curves.easeOut,
            );
      }).toList(),
    );
  }
}