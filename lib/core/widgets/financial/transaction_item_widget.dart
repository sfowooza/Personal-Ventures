import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/colors.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_utils.dart' as date_utils;
import '../../theme/app_theme.dart';

/// Transaction Item Widget with swipe actions and expandable details
///
/// Features:
/// - Category icon with color coding
/// - Description and date display
/// - Amount with color coding (income vs expense)
/// - Swipe actions (edit, delete, duplicate)
/// - Expansion for additional details
/// - Recurring transaction indicator
/// - Tags display
class TransactionItemWidget extends StatefulWidget {
  final int id;
  final String description;
  final double amount;
  final DateTime date;
  final String? category;
  final String? subcategory;
  final String? type; // 'income' or 'expense'
  final String? notes;
  final List<String>? tags;
  final bool isRecurring;
  final String? recurringFrequency;
  final String? vendor;
  final String? location;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onDuplicate;
  final bool showExpandable;
  final bool enableSwipe;
  final bool showDivider;

  const TransactionItemWidget({
    super.key,
    required this.id,
    required this.description,
    required this.amount,
    required this.date,
    this.category,
    this.subcategory,
    this.type,
    this.notes,
    this.tags,
    this.isRecurring = false,
    this.recurringFrequency,
    this.vendor,
    this.location,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onDuplicate,
    this.showExpandable = true,
    this.enableSwipe = true,
    this.showDivider = true,
  });

  @override
  State<TransactionItemWidget> createState() => _TransactionItemWidgetState();
}

class _TransactionItemWidgetState extends State<TransactionItemWidget>
    with SingleTickerProviderStateMixin {
  bool _isExpanded = false;
  late AnimationController _animationController;
  late Animation<double> _expandAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );
    _expandAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
      if (_isExpanded) {
        _animationController.forward();
      } else {
        _animationController.reverse();
      }
    });
  }

  Color _getCategoryColor() {
    if (widget.type == 'income') {
      return AppColors.incomeColor;
    }

    if (widget.category != null) {
      switch (widget.category!.toLowerCase()) {
        case 'family':
          return AppColors.familyColor;
        case 'personal':
          return AppColors.personalColor;
        case 'business':
          return AppColors.businessColor;
        case 'education':
          return AppColors.educationColor;
        case 'healthcare':
          return AppColors.healthcareColor;
        case 'transport':
          return AppColors.transportColor;
        case 'utilities':
          return AppColors.utilitiesColor;
        case 'food':
          return AppColors.foodColor;
        case 'entertainment':
          return AppColors.entertainmentColor;
        case 'shopping':
          return AppColors.shoppingColor;
        case 'investment':
          return AppColors.investmentCategoryColor;
        case 'charity':
          return AppColors.charityColor;
        case 'taxes':
          return AppColors.taxesColor;
        case 'insurance':
          return AppColors.insuranceColor;
        case 'debt':
          return AppColors.debtCategoryColor;
        default:
          return AppColors.expenseColor;
      }
    }

    return AppColors.expenseColor;
  }

  IconData _getCategoryIcon() {
    if (widget.type == 'income') {
      return Icons.trending_up;
    }

    if (widget.category != null) {
      switch (widget.category!.toLowerCase()) {
        case 'family':
          return Icons.family_restroom;
        case 'personal':
          return Icons.person;
        case 'business':
          return Icons.business;
        case 'education':
          return Icons.school;
        case 'healthcare':
          return Icons.medical_services;
        case 'transport':
          return Icons.directions_car;
        case 'utilities':
          return Icons.settings;
        case 'food':
          return Icons.restaurant;
        case 'entertainment':
          return Icons.movie;
        case 'shopping':
          return Icons.shopping_cart;
        case 'investment':
          return Icons.trending_up;
        case 'charity':
          return Icons.volunteer_activism;
        case 'taxes':
          return Icons.receipt_long;
        case 'insurance':
          return Icons.security;
        case 'debt':
          return Icons.money_off;
        default:
          return Icons.receipt;
      }
    }

    return Icons.receipt;
  }

  Widget _buildSlidableContent(Widget child) {
    if (!widget.enableSwipe) {
      return child;
    }

    return Slidable(
      key: ValueKey(widget.id),
      startActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          if (widget.onEdit != null)
            SlidableAction(
              onPressed: (_) => widget.onEdit?.call(),
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              icon: Icons.edit,
              label: 'Edit',
              spacing: 0,
            ),
          if (widget.onDuplicate != null)
            SlidableAction(
              onPressed: (_) => widget.onDuplicate?.call(),
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              icon: Icons.copy,
              label: 'Duplicate',
              spacing: 0,
            ),
        ],
      ),
      endActionPane: ActionPane(
        motion: const DrawerMotion(),
        children: [
          if (widget.onDelete != null)
            SlidableAction(
              onPressed: (_) => widget.onDelete?.call(),
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
              icon: Icons.delete,
              label: 'Delete',
              spacing: 0,
            ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isIncome = widget.type == 'income';
    final categoryColor = _getCategoryColor();
    final categoryIcon = _getCategoryIcon();

    return Column(
      children: [
        _buildSlidableContent(
          InkWell(
            onTap: widget.onTap,
            onLongPress: widget.showExpandable ? _toggleExpanded : null,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  left: BorderSide(
                    color: categoryColor.withOpacity(0.6),
                    width: 4,
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main content
                    Row(
                      children: [
                        // Category icon
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: categoryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            categoryIcon,
                            color: categoryColor,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 12),

                        // Description and date
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.description,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.isRecurring) ...[
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.autorenew,
                                      size: 16,
                                      color: Colors.grey.shade600,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today,
                                    size: 14,
                                    color: Colors.grey.shade600,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    date_utils.AppDateUtils.formatDisplay(widget.date),
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  if (widget.vendor != null) ...[
                                    const SizedBox(width: 12),
                                    Icon(
                                      Icons.store,
                                      size: 14,
                                      color: Colors.grey.shade600,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      widget.vendor!,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Colors.grey.shade600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Amount
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isIncome
                                  ? CurrencyFormatter.formatWithSign(widget.amount)
                                  : CurrencyFormatter.format(widget.amount),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isIncome
                                    ? AppColors.incomeColor
                                    : AppColors.expenseColor,
                              ),
                            ),
                            if (widget.showExpandable)
                              AnimatedRotation(
                                turns: _isExpanded ? 0.5 : 0,
                                duration: AppTheme.fastAnimation,
                                child: Icon(
                                  Icons.expand_more,
                                  size: 20,
                                  color: Colors.grey.shade400,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),

                    // Tags
                    if (widget.tags != null && widget.tags!.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: widget.tags!.take(3).map((tag) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],

                    // Expandable details
                    if (widget.showExpandable)
                      SizeTransition(
                        sizeFactor: _expandAnimation,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Divider(),
                              const SizedBox(height: 8),
                              if (widget.subcategory != null) ...[
                                _buildDetailRow('Subcategory', widget.subcategory!),
                                const SizedBox(height: 6),
                              ],
                              if (widget.recurringFrequency != null) ...[
                                _buildDetailRow(
                                  'Recurring',
                                  widget.recurringFrequency!,
                                  icon: Icons.autorenew,
                                ),
                                const SizedBox(height: 6),
                              ],
                              if (widget.location != null) ...[
                                _buildDetailRow(
                                  'Location',
                                  widget.location!,
                                  icon: Icons.location_on,
                                ),
                                const SizedBox(height: 6),
                              ],
                              if (widget.notes != null && widget.notes!.isNotEmpty)
                                _buildDetailRow('Notes', widget.notes!),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ).animate().fadeIn(duration: 300.ms).slideX(begin: -0.1, duration: 300.ms),
        ),
        if (widget.showDivider) Divider(height: 1, color: Colors.grey.shade200),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, {IconData? icon}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 16, color: Colors.grey.shade600),
          const SizedBox(width: 8),
        ],
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.black87,
            ),
          ),
        ),
      ],
    );
  }
}