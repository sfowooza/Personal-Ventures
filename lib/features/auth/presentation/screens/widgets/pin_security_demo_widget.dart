import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// PIN security demonstration widget showing animated PIN entry
class PinSecurityDemoWidget extends StatefulWidget {
  final Color color;

  const PinSecurityDemoWidget({
    super.key,
    required this.color,
  });

  @override
  State<PinSecurityDemoWidget> createState() => _PinSecurityDemoWidgetState();
}

class _PinSecurityDemoWidgetState extends State<PinSecurityDemoWidget> {
  final List<int> _demoPin = [];
  final int _targetPinLength = 4;
  bool _isAnimating = true;

  @override
  void initState() {
    super.initState();
    _startDemoAnimation();
  }

  @override
  void dispose() {
    _isAnimating = false;
    super.dispose();
  }

  void _startDemoAnimation() async {
    if (!_isAnimating) return;

    await Future.delayed(const Duration(milliseconds: 500));

    for (int i = 1; i <= _targetPinLength; i++) {
      if (!_isAnimating) return;
      setState(() {
        _demoPin.add(i);
      });
      await Future.delayed(const Duration(milliseconds: 800));
    }

    if (!_isAnimating) return;
    await Future.delayed(const Duration(milliseconds: 1000));

    // Reset and repeat
    setState(() {
      _demoPin.clear();
    });

    if (_isAnimating) {
      _startDemoAnimation();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Security shield icon
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                widget.color,
                widget.color.withOpacity(0.7),
              ],
            ),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: widget.color.withOpacity(0.4),
                blurRadius: 20,
                spreadRadius: 5,
              ),
            ],
          ),
          child: Icon(
            Icons.security,
            color: Colors.white,
            size: 60,
          ),
        ).animate(onPlay: (controller) => controller.repeat(reverse: true))
            .scale(duration: 2000.ms, curve: Curves.easeInOut, begin: Offset(1.0, 1.0), end: Offset(1.05, 1.05))
            .shimmer(duration: 2000.ms, color: Colors.white.withOpacity(0.3)),

        const SizedBox(height: 40),

        // PIN dots display
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            _targetPinLength,
            (index) => _buildPinDot(index),
          ),
        ).animate()
            .fadeIn(duration: 600.ms)
            .slideY(begin: 0.2, end: 0),

        const SizedBox(height: 24),

        // Security features
        _buildSecurityFeature(Icons.fingerprint, 'Biometric', 0),
        const SizedBox(height: 12),
        _buildSecurityFeature(Icons.lock, 'PIN Protection', 1),
        const SizedBox(height: 12),
        _buildSecurityFeature(Icons.phone_android, 'Local Storage', 2),
      ],
    );
  }

  Widget _buildPinDot(int index) {
    final isFilled = index < _demoPin.length;
    final isCurrent = index == _demoPin.length;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: isCurrent ? 20 : 16,
        height: isCurrent ? 20 : 16,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isFilled ? widget.color : widget.color.withOpacity(0.2),
          border: Border.all(
            color: widget.color,
            width: 2,
          ),
          boxShadow: isFilled
              ? [
                  BoxShadow(
                    color: widget.color.withOpacity(0.5),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ]
              : null,
        ),
        child: isFilled
            ? Center(
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                ),
              )
            : null,
      ).animate(
        target: isFilled ? 1 : 0,
      )
          .scale(duration: 200.ms, curve: Curves.elasticOut)
          .then()
          .shimmer(duration: 500.ms, color: Colors.white.withOpacity(0.5)),
    );
  }

  Widget _buildSecurityFeature(IconData icon, String label, int index) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: widget.color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: widget.color,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ).animate(
      onPlay: (controller) => controller.repeat(reverse: true),
    )
        .fadeIn(duration: 600.ms, delay: (index * 200).ms)
        .slideX(begin: -0.1, end: 0.1, duration: 3000.ms);
  }
}