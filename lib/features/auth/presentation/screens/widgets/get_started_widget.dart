import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:personal_ventures/core/constants/colors.dart';
import 'package:personal_ventures/core/theme/app_theme.dart';
import 'package:personal_ventures/core/widgets/custom_button.dart';

/// Get started widget with enhanced animation and call-to-action
class GetStartedWidget extends StatelessWidget {
  final VoidCallback onPressed;

  const GetStartedWidget({
    super.key,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Success checkmark animation
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppTheme.venturesPrimary,
                AppTheme.venturesSecondary,
              ],
            ),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            color: Colors.white,
            size: 48,
          ),
        ).animate()
            .scale(
              duration: 800.ms,
              curve: Curves.elasticOut,
              begin: const Offset(0, 0),
              end: const Offset(1, 1),
            )
            .fadeIn(duration: 600.ms)
            .then()
            .shimmer(duration: 2000.ms, color: Colors.white.withOpacity(0.4))
            .then()
            .scale(duration: 1000.ms, begin: const Offset(1, 1), end: const Offset(1.1, 1.1))
            .then()
            .scale(duration: 1000.ms, begin: const Offset(1.1, 1.1), end: const Offset(1, 1)),

        const SizedBox(height: 24),

        // Encouraging text
        Text(
          "You're all set!",
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.grey900,
          ),
          textAlign: TextAlign.center,
        ).animate()
            .fadeIn(duration: 600.ms, delay: 200.ms)
            .slideY(begin: 0.3, end: 0),

        const SizedBox(height: 8),

        Text(
          "Start managing your finances today",
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ).animate()
            .fadeIn(duration: 600.ms, delay: 300.ms)
            .slideY(begin: 0.3, end: 0),

        const SizedBox(height: 24),

        // Enhanced get started button
        CustomButton(
          text: 'Get Started',
          onPressed: onPressed,
          icon: Icons.rocket_launch,
        ).animate()
            .fadeIn(duration: 600.ms, delay: 400.ms)
            .slideY(begin: 0.3, end: 0),

        const SizedBox(height: 16),

        // Quick feature highlights
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildQuickFeature(Icons.speed, 'Fast'),
            _buildQuickFeature(Icons.cloud_done, 'Secure'),
            _buildQuickFeature(Icons.insights, 'Smart'),
          ],
        ).animate()
            .fadeIn(duration: 600.ms, delay: 600.ms)
            .slideY(begin: 0.3, end: 0),
      ],
    );
  }

  Widget _buildQuickFeature(IconData icon, String label) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppTheme.venturesPrimary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 20,
            color: AppTheme.venturesPrimary,
          ),
        ).animate()
            .scale(duration: 1500.ms, begin: const Offset(1.0, 1.0), end: const Offset(1.1, 1.1))
            .then()
            .scale(duration: 1500.ms, begin: const Offset(1.1, 1.1), end: const Offset(1.0, 1.0)),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}