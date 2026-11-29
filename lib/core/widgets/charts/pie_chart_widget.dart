import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../animations/animation_utils.dart';

class PieChartWidget extends StatefulWidget {
  final Map<String, double> data;
  final Map<String, Color>? colors;
  final String? centerText;

  const PieChartWidget({
    super.key,
    required this.data,
    this.colors,
    this.centerText,
  });

  @override
  State<PieChartWidget> createState() => _PieChartWidgetState();
}

class _PieChartWidgetState extends State<PieChartWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
    // MediaQuery is not available in initState; defer to didChangeDependencies.
  }

  bool _animationStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted) return;
    _animationStarted = true;
    // Reduced motion: show the final slices immediately.
    if (useReducedMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.data.isEmpty) {
      return SizedBox(
        height: 200,
        child: Center(
          child: Text(
            'No data available',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }

    final defaultColors = <String, Color>{
      for (int i = 0; i < widget.data.keys.length; i++)
        widget.data.keys.elementAt(i): _getDefaultColor(i),
    };

    final chartColors = widget.colors ?? defaultColors;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          height: 200,
          child: PieChart(
            PieChartData(
              sectionsSpace: 3,
              centerSpaceRadius: widget.centerText != null ? 45 : 0,
              sections: widget.data.entries.map((entry) {
                final value = entry.value;
                final total = widget.data.values.reduce((a, b) => a + b);
                final percentage = (value / total * 100);
                final color = chartColors[entry.key]!;

                return PieChartSectionData(
                  color: color,
                  value: value * _animation.value,
                  title: _animation.value > 0.8
                      ? '${percentage.toStringAsFixed(1)}%'
                      : '',
                  radius: 55,
                  titleStyle: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  badgeWidget: _animation.value > 0.8
                      ? _Badge(
                          color: color,
                          size: 16,
                        )
                      : null,
                  badgePositionPercentageOffset: .98,
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Color _getDefaultColor(int index) {
    final colors = [
      const Color(0xFF00C853),
      const Color(0xFF2196F3),
      const Color(0xFF9C27B0),
      const Color(0xFFFF9800),
      const Color(0xFFF44336),
      const Color(0xFF00BCD4),
      const Color(0xFF4CAF50),
      const Color(0xFFE91E63),
    ];
    return colors[index % colors.length];
  }
}

class _Badge extends StatelessWidget {
  final Color color;
  final double size;

  const _Badge({
    required this.color,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.2),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
    );
  }
}
