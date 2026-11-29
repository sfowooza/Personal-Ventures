import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../animations/animation_utils.dart';
import '../../theme/app_theme.dart';

class LineChartWidget extends StatefulWidget {
  final List<double> data;
  final List<String>? labels;
  final Color? lineColor;
  final bool showArea;

  const LineChartWidget({
    super.key,
    required this.data,
    this.labels,
    this.lineColor,
    this.showArea = true,
  });

  @override
  State<LineChartWidget> createState() => _LineChartWidgetState();
}

class _LineChartWidgetState extends State<LineChartWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  int? touchedIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _animation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutCubic),
    );
    // MediaQuery is not available in initState; defer to didChangeDependencies.
  }

  bool _animationStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_animationStarted) return;
    _animationStarted = true;
    // Reduced motion: draw the final line immediately.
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

    final color = widget.lineColor ?? Theme.of(context).colorScheme.primary;
    final spots = List.generate(
      widget.data.length,
      (index) => FlSpot(index.toDouble(), widget.data[index]),
    );

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          height: 200,
          child: LineChart(
            LineChartData(
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: _calculateInterval(),
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: Theme.of(context)
                        .colorScheme
                        .outlineVariant
                        .withOpacity(0.35),
                    strokeWidth: 1,
                  );
                },
              ),
              titlesData: FlTitlesData(
                show: true,
                rightTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                topTitles: AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: widget.labels != null,
                    reservedSize: 30,
                    interval: _calculateLabelInterval(),
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index >= 0 && index < widget.labels!.length) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            widget.labels![index],
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                          ),
                        );
                      }
                      return const Text('');
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 60,
                    interval: _calculateInterval(),
                    getTitlesWidget: (value, meta) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: Text(
                          _formatValue(value),
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: false,
              ),
              minX: 0,
              maxX: (widget.data.length - 1).toDouble(),
              minY: _calculateMinY(),
              maxY: _calculateMaxY(),
              lineBarsData: [
                LineChartBarData(
                  spots: spots
                      .map((spot) => FlSpot(spot.x, spot.y * _animation.value))
                      .toList(),
                  isCurved: true,
                  curveSmoothness: 0.4,
                  gradient: LinearGradient(
                    colors: [
                      color,
                      color.withOpacity(0.8),
                    ],
                  ),
                  barWidth: 3,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      final isTouched = touchedIndex == index;
                      return FlDotCirclePainter(
                        radius: isTouched ? 6 : 4,
                        color: color,
                        strokeWidth: 2,
                        strokeColor: Colors.white,
                      );
                    },
                  ),
                  belowBarData: widget.showArea
                      ? BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              color.withOpacity(0.3),
                              color.withOpacity(0.1),
                              color.withOpacity(0.0),
                            ],
                            stops: const [0.0, 0.5, 1.0],
                          ),
                        )
                      : null,
                ),
              ],
              lineTouchData: LineTouchData(
                enabled: true,
                touchSpotThreshold: 20,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (touchedSpot) => color.withOpacity(0.9),
                  tooltipRoundedRadius: AppTheme.radiusSm.toDouble(),
                  tooltipPadding: const EdgeInsets.all(12),
                  getTooltipItems: (touchedSpots) {
                    return touchedSpots.map((spot) {
                      return LineTooltipItem(
                        _formatValue(spot.y),
                        TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      );
                    }).toList();
                  },
                ),
                handleBuiltInTouches: true,
              ),
            ),
          ),
        );
      },
    );
  }

  double _calculateMinY() {
    if (widget.data.isEmpty) return 0;
    final minValue = widget.data.reduce((a, b) => a < b ? a : b);
    return minValue > 0 ? 0 : minValue;
  }

  double _calculateMaxY() {
    if (widget.data.isEmpty) return 100;
    final maxValue = widget.data.reduce((a, b) => a > b ? a : b);
    return maxValue * 1.1;
  }

  double _calculateInterval() {
    if (widget.data.isEmpty) return 1;
    final range = _calculateMaxY() - _calculateMinY();
    if (range == 0) return 1;
    return range / 5;
  }

  double _calculateLabelInterval() {
    if (widget.labels == null || widget.labels!.isEmpty) return 1;
    final maxLabels = 6;
    final step = (widget.data.length / maxLabels).ceil().toDouble();
    return step < 1 ? 1 : step;
  }

  String _formatValue(double value) {
    if (value.abs() >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value.abs() >= 1000) {
      return '${(value / 1000).toStringAsFixed(1)}K';
    }
    return value.toStringAsFixed(0);
  }
}
