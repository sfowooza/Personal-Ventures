import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Animated progress indicator widget for onboarding pages
class ProgressIndicatorWidget extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final Color primaryColor;

  const ProgressIndicatorWidget({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.primaryColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(totalPages, (index) {
          return _buildIndicator(index);
        }),
      ),
    );
  }

  Widget _buildIndicator(int index) {
    final isActive = index == currentPage;
    final isCompleted = index < currentPage;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: GestureDetector(
        onTap: () {
          // Handle tap to jump to page (optional)
        },
        child: Container(
          width: isActive ? 32 : 12,
          height: 12,
          decoration: BoxDecoration(
            gradient: isActive
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      primaryColor,
                      primaryColor.withOpacity(0.7),
                    ],
                  )
                : null,
            color: isCompleted ? primaryColor : primaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(6),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: primaryColor.withOpacity(0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
        ),
      ).animate(target: isActive ? 1 : 0)
          .scale(
            duration: 400.ms,
            curve: Curves.easeInOut,
            begin: const Offset(1.0, 1.0),
            end: const Offset(1.3, 1.3),
          )
          .then()
          .shimmer(duration: 1500.ms, color: Colors.white.withOpacity(0.4)),
    );
  }
}