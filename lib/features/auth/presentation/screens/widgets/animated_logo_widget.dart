import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Animated logo widget with scale, fade, and rotation effects
class AnimatedLogoWidget extends StatelessWidget {
  final Color primaryColor;

  const AnimatedLogoWidget({
    super.key,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: 200,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer rotating ring
            Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: primaryColor.withOpacity(0.3),
                  width: 2,
                ),
              ),
            ).animate().rotate(duration: 20000.ms, curve: Curves.linear),

            // Middle rotating ring (opposite direction)
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: primaryColor.withOpacity(0.5),
                  width: 3,
                ),
              ),
            ).animate().rotate(duration: 15000.ms, curve: Curves.linear, begin: 1.0, end: -1.0),

            // Inner pulsing circle
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    primaryColor,
                    primaryColor.withOpacity(0.6),
                  ],
                ),
              ),
            ).animate()
                .scale(duration: 1500.ms, curve: Curves.easeInOut, begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1))
                .fadeIn(duration: 800.ms),

            // Central wallet icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: primaryColor.withOpacity(0.3),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: Icon(
                Icons.account_balance_wallet,
                size: 40,
                color: primaryColor,
              ),
            ).animate()
                .scale(duration: 800.ms, curve: Curves.elasticOut, begin: Offset(0, 0), end: Offset(1, 1))
                .fadeIn(duration: 600.ms),

            // Floating decorative elements — simple fade only, no long move chains
            _buildFloatingDot(primaryColor, -60, -30, 0),
            _buildFloatingDot(primaryColor, 60, -40, 200),
            _buildFloatingDot(primaryColor, -50, 50, 400),
            _buildFloatingDot(primaryColor, 55, 45, 600),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingDot(Color color, double offsetX, double offsetY, int delay) {
    return Positioned(
      left: 100 + offsetX,
      top: 100 + offsetY,
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withOpacity(0.6),
        ),
      ),
    ).animate(delay: Duration(milliseconds: delay))
        .fadeIn(duration: 600.ms);
  }
}