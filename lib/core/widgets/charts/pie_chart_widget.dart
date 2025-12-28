import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class PieChartWidget extends StatelessWidget {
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
  Widget build(BuildContext context) {
    if (data.isEmpty) {
      return const SizedBox(
        height: 200,
        child: Center(
          child: Text('No data available'),
        ),
      );
    }

    final defaultColors = <String, Color>{
      for (int i = 0; i < data.keys.length; i++)
        data.keys.elementAt(i): _getDefaultColor(i),
    };

    final chartColors = colors ?? defaultColors;

    return SizedBox(
      height: 200,
      child: PieChart(
        PieChartData(
          sectionsSpace: 2,
          centerSpaceRadius: centerText != null ? 40 : 0,
          sections: data.entries.map((entry) {
            final index = data.keys.toList().indexOf(entry.key);
            final value = entry.value;
            final total = data.values.reduce((a, b) => a + b);
            final percentage = (value / total * 100);

            return PieChartSectionData(
              color: chartColors[entry.key],
              value: value,
              title: '${percentage.toStringAsFixed(1)}%',
              radius: 50,
              titleStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            );
          }).toList(),
        ),
      ),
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
