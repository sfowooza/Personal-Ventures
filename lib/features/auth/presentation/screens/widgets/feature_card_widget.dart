import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// Feature cards widget showing app capabilities with animated cards
class FeatureCardWidget extends StatelessWidget {
  final Color color;

  const FeatureCardWidget({
    super.key,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final features = [
      {'icon': Icons.account_balance_wallet, 'label': 'Income', 'color': color},
      {'icon': Icons.shopping_cart, 'label': 'Expenses', 'color': Colors.blue.shade700},
      {'icon': Icons.trending_up, 'label': 'Investments', 'color': Colors.green.shade700},
      {'icon': Icons.savings, 'label': 'Savings', 'color': Colors.orange.shade700},
      {'icon': Icons.credit_card, 'label': 'Debts', 'color': Colors.red.shade700},
      {'icon': Icons.assignment, 'label': 'Budget', 'color': Colors.purple.shade700},
      {'icon': Icons.security, 'label': 'Secure PIN', 'color': Colors.indigo.shade700},
      {'icon': Icons.table_chart, 'label': 'Export', 'color': Colors.teal.shade700},
    ];

    return SizedBox(
      height: 220,
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          childAspectRatio: 1,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemCount: features.length,
        itemBuilder: (context, index) {
          final feature = features[index];
          return _buildFeatureCard(
            icon: feature['icon'] as IconData,
            label: feature['label'] as String,
            cardColor: feature['color'] as Color,
            index: index,
          );
        },
      ),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String label,
    required Color cardColor,
    required int index,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cardColor.withOpacity(0.8),
            cardColor.withOpacity(0.6),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: cardColor.withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 24,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ).animate()
        .fadeIn(duration: 600.ms, delay: Duration(milliseconds: index * 100))
        .scale(
          duration: 600.ms,
          delay: Duration(milliseconds: index * 100),
          begin: const Offset(0.8, 0.8),
          end: const Offset(1.0, 1.0),
        );
  }
}