import 'package:flutter/material.dart';
import '../../../../core/constants/colors.dart';
import '../../../../services/ai/financial_insights_service.dart' as ai_service;

/// Extension to get Flutter Color from InsightPriority
extension InsightPriorityColor on ai_service.InsightPriority {
  Color get color {
    switch (this) {
      case ai_service.InsightPriority.critical:
        return AppColors.statusError; // Red
      case ai_service.InsightPriority.warning:
        return AppColors.statusWarning; // Orange
      case ai_service.InsightPriority.suggestion:
        return AppColors.statusInfo; // Blue
      case ai_service.InsightPriority.positive:
        return AppColors.statusSuccess; // Green
      case ai_service.InsightPriority.info:
        return AppColors.grey500; // Grey
    }
  }

  String get label {
    switch (this) {
      case ai_service.InsightPriority.critical:
        return 'URGENT';
      case ai_service.InsightPriority.warning:
        return 'ATTENTION NEEDED';
      case ai_service.InsightPriority.suggestion:
        return 'SUGGESTION';
      case ai_service.InsightPriority.positive:
        return 'GOOD NEWS';
      case ai_service.InsightPriority.info:
        return 'INFO';
    }
  }
}

/// Extension to get icon for InsightType
extension InsightTypeIcon on ai_service.InsightType {
  IconData get icon {
    switch (this) {
      case ai_service.InsightType.cashFlow:
        return Icons.payments;
      case ai_service.InsightType.spending:
        return Icons.shopping_cart;
      case ai_service.InsightType.savings:
        return Icons.savings;
      case ai_service.InsightType.investment:
        return Icons.trending_up;
      case ai_service.InsightType.debt:
        return Icons.account_balance_wallet;
      case ai_service.InsightType.budget:
        return Icons.pie_chart;
      case ai_service.InsightType.income:
        return Icons.attach_money;
      case ai_service.InsightType.health:
        return Icons.favorite;
      case ai_service.InsightType.trend:
        return Icons.show_chart;
      case ai_service.InsightType.recommendation:
        return Icons.lightbulb;
    }
  }
}
