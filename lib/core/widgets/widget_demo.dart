import 'package:flutter/material.dart';
import 'package:personal_ventures/core/widgets/widgets.dart';

/// Demo page showcasing all the custom UI widgets
class WidgetDemoPage extends StatelessWidget {
  const WidgetDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('UI Widgets Demo'),
        backgroundColor: Colors.blue,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Glass Cards Section
            const Text(
              'Glass Cards',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GlassCard(
                    child: const Text('Basic Glass Card'),
                    gradientColors: [Colors.blue, Colors.purple],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GlassCardWithGradientBorder(
                    child: const Text('Gradient Border'),
                    gradientColors: [Colors.pink, Colors.orange],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Animated Counters Section
            const Text(
              'Animated Counters',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GlassCard(
              child: Column(
                children: [
                  const AnimatedCounter(
                    value: 1234.56,
                    prefix: '\$',
                    suffix: ' USD',
                    decimalPlaces: 2,
                  ),
                  const SizedBox(height: 16),
                  FinancialCounter(
                    amount: 1234.56,
                    previousAmount: 1000.00,
                    currencySymbol: '\$',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Gradient Buttons Section
            const Text(
              'Gradient Buttons',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: GradientButton(
                    text: 'Get Started',
                    gradientColors: [Colors.blue, Colors.purple],
                    onPressed: () {},
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: GradientButton(
                    text: 'Learn More',
                    gradientColors: [Colors.pink, Colors.orange],
                    onPressed: () {},
                    icon: Icons.arrow_forward,
                    iconPosition: IconPosition.right,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            GradientButton(
              text: 'Glass Button',
              gradientColors: [Colors.teal, Colors.cyan],
              onPressed: () {},
              width: double.infinity,
            ),
            const SizedBox(height: 32),

            // Shimmer Widgets Section
            const Text(
              'Shimmer Widgets',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                ShimmerWidget.rectangular(width: 100, height: 20),
                const SizedBox(width: 16),
                ShimmerWidget.circular(size: 40),
              ],
            ),
            const SizedBox(height: 16),
            ShimmerCard(
              showAvatar: true,
              linesOfText: 3,
              showActionButton: true,
            ),
            const SizedBox(height: 32),

            // Action Cards Section
            const Text(
              'Action Cards',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            ActionCard(
              icon: Icons.wallet,
              iconGradientColors: [Colors.blue, Colors.purple],
              title: 'Wallet',
              subtitle: 'Manage your finances',
              onTap: () {},
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                CompactActionCard(
                  icon: Icons.settings,
                  title: 'Settings',
                  iconGradientColors: [Colors.grey, Colors.black87],
                  onTap: () {},
                ),
                CompactActionCard(
                  icon: Icons.notifications,
                  title: 'Alerts',
                  iconGradientColors: [Colors.red, Colors.orange],
                  onTap: () {},
                ),
                CompactActionCard(
                  icon: Icons.analytics,
                  title: 'Analytics',
                  iconGradientColors: [Colors.green, Colors.teal],
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Category Chips Section
            const Text(
              'Category Chips',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                CategoryChip(
                  icon: Icons.food_bank,
                  label: 'Food',
                  color: Colors.orange,
                  isSelected: true,
                  onTap: () {},
                ),
                CategoryChip(
                  icon: Icons.shopping_cart,
                  label: 'Shopping',
                  color: Colors.purple,
                  isSelected: false,
                  onTap: () {},
                ),
                CategoryChip(
                  icon: Icons.directions_car,
                  label: 'Transport',
                  color: Colors.blue,
                  isSelected: false,
                  onTap: () {},
                ),
                CategoryChip(
                  icon: Icons.home,
                  label: 'Housing',
                  color: Colors.green,
                  isSelected: false,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                CategoryChipCircle(
                  icon: Icons.restaurant,
                  label: 'Dining',
                  color: Colors.red,
                  isSelected: true,
                  onTap: () {},
                ),
                CategoryChipCircle(
                  icon: Icons.movie,
                  label: 'Entertainment',
                  color: Colors.pink,
                  isSelected: false,
                  onTap: () {},
                ),
                CategoryChipCircle(
                  icon: Icons.sports,
                  label: 'Sports',
                  color: Colors.amber,
                  isSelected: false,
                  onTap: () {},
                ),
                CategoryChipCircle(
                  icon: Icons.book,
                  label: 'Education',
                  color: Colors.indigo,
                  isSelected: false,
                  onTap: () {},
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Stat Cards Section
            const Text(
              'Stat Cards',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              children: [
                StatCard(
                  title: 'Total Income',
                  value: 12500.50,
                  prefix: '\$',
                  icon: Icons.trending_up,
                  iconGradientColors: [Colors.green, Colors.teal],
                  trendValue: 12.5,
                  trendDirection: TrendDirection.up,
                ),
                StatCard(
                  title: 'Total Expenses',
                  value: 8750.25,
                  prefix: '\$',
                  icon: Icons.trending_down,
                  iconGradientColors: [Colors.red, Colors.orange],
                  trendValue: 8.3,
                  trendDirection: TrendDirection.down,
                ),
                CompactStatCard(
                  title: 'Savings',
                  value: 5250.00,
                  prefix: '\$',
                  icon: Icons.savings,
                  color: Colors.blue,
                ),
                CompactStatCard(
                  title: 'Investments',
                  value: 3200.75,
                  prefix: '\$',
                  icon: Icons.account_balance,
                  color: Colors.purple,
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Progress Circles Section
            const Text(
              'Progress Circles',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ProgressCircle(
                  progress: 0.75,
                  centerText: '75%',
                  gradientColors: [Colors.blue, Colors.purple],
                  size: 100,
                ),
                ProgressCircle(
                  progress: 0.45,
                  centerText: '45%',
                  gradientColors: [Colors.pink, Colors.orange],
                  size: 100,
                ),
                ProgressCircle(
                  progress: 0.90,
                  centerText: '90%',
                  gradientColors: [Colors.green, Colors.teal],
                  size: 100,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                CompactProgressCircle(
                  progress: 0.6,
                  size: 60,
                  gradientColors: [Colors.amber, Colors.orange],
                ),
                GoalProgressCircle(
                  current: 750,
                  target: 1000,
                  label: 'Savings Goal',
                  prefix: '\$',
                  gradientColors: [Colors.pink, Colors.red],
                  size: 100,
                ),
                CompactProgressCircle(
                  progress: 0.8,
                  size: 60,
                  gradientColors: [Colors.indigo, Colors.purple],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}