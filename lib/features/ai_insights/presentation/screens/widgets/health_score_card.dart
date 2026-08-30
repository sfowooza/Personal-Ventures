import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../../core/constants/colors.dart';

/// Card displaying the financial health score with visual indicators
class HealthScoreCard extends StatelessWidget {
  final int score;
  final double incomeStability;
  final double savingsRate;
  final double debtManagement;
  final double budgetDiscipline;

  const HealthScoreCard({
    super.key,
    required this.score,
    this.incomeStability = 0.0,
    this.savingsRate = 0.0,
    this.debtManagement = 0.0,
    this.budgetDiscipline = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scoreData = _getScoreData(score);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scoreData.color.withOpacity(0.15),
            scoreData.color.withOpacity(0.05),
            theme.colorScheme.surface.withOpacity(0.9),
          ],
        ),
        border: Border.all(
          color: scoreData.color.withOpacity(0.3),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: scoreData.color.withOpacity(0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              scoreData.color.withOpacity(0.15),
              scoreData.color.withOpacity(0.05),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Icon(
                    Icons.favorite,
                    color: scoreData.color,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Financial Health Score',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Score Display
              Row(
                children: [
                  // Circular Score Indicator
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: Stack(
                      children: [
                        // Background circle
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: 1,
                            strokeWidth: 10,
                            backgroundColor: theme.colorScheme.surfaceContainerHighest,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              theme.colorScheme.surfaceContainerHighest,
                            ),
                          ),
                        ),
                        // Progress circle
                        SizedBox(
                          width: 100,
                          height: 100,
                          child: CircularProgressIndicator(
                            value: score / 100,
                            strokeWidth: 10,
                            backgroundColor: Colors.transparent,
                            valueColor: AlwaysStoppedAnimation<Color>(scoreData.color),
                          ),
                        )
                            .animate(onPlay: (controller) => controller.repeat(reverse: true))
                            .scale(
                              begin: const Offset(1.0, 1.0),
                              end: const Offset(1.03, 1.03),
                              duration: 2000.ms,
                              curve: Curves.easeInOut,
                            ),
                        // Score text
                        Center(
                          child: Text(
                            '$score',
                            style: theme.textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: scoreData.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  // Score Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: scoreData.color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: scoreData.color),
                          ),
                          child: Text(
                            scoreData.label,
                            style: TextStyle(
                              color: scoreData.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          scoreData.description,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Score Breakdown
              _ScoreBreakdownRow(
                label: 'Income Stability',
                value: incomeStability,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(height: 8),
              _ScoreBreakdownRow(
                label: 'Savings Rate',
                value: savingsRate,
                color: AppColors.secondaryGreen,
              ),
              const SizedBox(height: 8),
              _ScoreBreakdownRow(
                label: 'Debt Management',
                value: debtManagement,
                color: AppColors.primaryOrange,
              ),
              const SizedBox(height: 8),
              _ScoreBreakdownRow(
                label: 'Budget Discipline',
                value: budgetDiscipline,
                color: AppColors.primaryPurple,
              ),
            ],
          ),
        ),
      ),
    );
  }

  _ScoreData _getScoreData(int score) {
    if (score >= 80) {
      return _ScoreData(
        color: AppColors.healthExcellent,
        label: 'Excellent',
        description: 'Your finances are in great shape!',
      );
    } else if (score >= 60) {
      return _ScoreData(
        color: AppColors.healthGood,
        label: 'Good',
        description: 'Room for improvement.',
      );
    } else if (score >= 40) {
      return _ScoreData(
        color: AppColors.healthFair,
        label: 'Fair',
        description: 'Some areas need attention.',
      );
    } else {
      return _ScoreData(
        color: AppColors.healthCritical,
        label: 'Poor',
        description: 'Immediate action recommended.',
      );
    }
  }
}

class _ScoreData {
  final Color color;
  final String label;
  final String description;

  const _ScoreData({
    required this.color,
    required this.label,
    required this.description,
  });
}

class _ScoreBreakdownRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;

  const _ScoreBreakdownRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: value,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 8,
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 35,
          child: Text(
            '${(value * 100).toInt()}%',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.right,
          ),
        ),
      ],
    );
  }
}
