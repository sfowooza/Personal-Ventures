import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_utils.dart' as date_utils;

/// Date Range Picker Widget with preset ranges and custom date selection
///
/// Features:
/// - Preset date ranges (Today, Yesterday, Week, Month, Year, Custom)
/// - Custom date range selection with calendar
/// - Visual calendar preview
/// - Quick select functionality
/// - Range validation
/// - Callback for selection changes
class DateRangePickerWidget extends StatefulWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final Function(DateTime?, DateTime?) onDateRangeChanged;
  final List<DateRangePreset>? presets;
  final bool showCalendarPreview;
  final bool allowCustomRange;
  final EdgeInsetsGeometry? padding;
  final bool compactMode;
  final int maxDaysRange;

  const DateRangePickerWidget({
    super.key,
    this.startDate,
    this.endDate,
    required this.onDateRangeChanged,
    this.presets,
    this.showCalendarPreview = true,
    this.allowCustomRange = true,
    this.padding,
    this.compactMode = false,
    this.maxDaysRange = 3650, // ~10 years
  });

  @override
  State<DateRangePickerWidget> createState() => _DateRangePickerWidgetState();
}

class _DateRangePickerWidgetState extends State<DateRangePickerWidget> {
  DateTime? _startDate;
  DateTime? _endDate;
  DateRangePreset? _selectedPreset;

  @override
  void initState() {
    super.initState();
    _startDate = widget.startDate;
    _endDate = widget.endDate;
    _determineSelectedPreset();
  }

  @override
  void didUpdateWidget(DateRangePickerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.startDate != widget.startDate || oldWidget.endDate != widget.endDate) {
      _startDate = widget.startDate;
      _endDate = widget.endDate;
      _determineSelectedPreset();
    }
  }

  void _determineSelectedPreset() {
    if (_startDate == null || _endDate == null) {
      _selectedPreset = null;
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    if (_isSameDay(_startDate!, today) && _isSameDay(_endDate!, today)) {
      _selectedPreset = DateRangePreset.today;
      return;
    }

    if (_isSameDay(_startDate!, yesterday) && _isSameDay(_endDate!, yesterday)) {
      _selectedPreset = DateRangePreset.yesterday;
      return;
    }

    final thisWeekStart = today.subtract(Duration(days: today.weekday - 1));
    if (_isSameDay(_startDate!, thisWeekStart) && _isSameDay(_endDate!, today)) {
      _selectedPreset = DateRangePreset.thisWeek;
      return;
    }

    final lastWeekStart = thisWeekStart.subtract(const Duration(days: 7));
    final lastWeekEnd = thisWeekStart.subtract(const Duration(days: 1));
    if (_isSameDay(_startDate!, lastWeekStart) && _isSameDay(_endDate!, lastWeekEnd)) {
      _selectedPreset = DateRangePreset.lastWeek;
      return;
    }

    final thisMonthStart = DateTime(today.year, today.month, 1);
    if (_isSameDay(_startDate!, thisMonthStart) && _isSameDay(_endDate!, today)) {
      _selectedPreset = DateRangePreset.thisMonth;
      return;
    }

    final lastMonthEnd = thisMonthStart.subtract(const Duration(days: 1));
    final lastMonthStart = DateTime(lastMonthEnd.year, lastMonthEnd.month, 1);
    if (_isSameDay(_startDate!, lastMonthStart) && _isSameDay(_endDate!, lastMonthEnd)) {
      _selectedPreset = DateRangePreset.lastMonth;
      return;
    }

    final thisYearStart = DateTime(today.year, 1, 1);
    if (_isSameDay(_startDate!, thisYearStart) && _isSameDay(_endDate!, today)) {
      _selectedPreset = DateRangePreset.thisYear;
      return;
    }

    _selectedPreset = null;
  }

  bool _isSameDay(DateTime date1, DateTime date2) {
    return date1.year == date2.year &&
        date1.month == date2.month &&
        date1.day == date2.day;
  }

  void _selectPreset(DateRangePreset preset) {
    setState(() {
      _selectedPreset = preset;
    });

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? start;
    DateTime? end;

    switch (preset) {
      case DateRangePreset.today:
        start = today;
        end = today;
        break;
      case DateRangePreset.yesterday:
        final yesterday = today.subtract(const Duration(days: 1));
        start = yesterday;
        end = yesterday;
        break;
      case DateRangePreset.thisWeek:
        start = today.subtract(Duration(days: today.weekday - 1));
        end = today;
        break;
      case DateRangePreset.lastWeek:
        final thisWeekStart = today.subtract(Duration(days: today.weekday - 1));
        start = thisWeekStart.subtract(const Duration(days: 7));
        end = thisWeekStart.subtract(const Duration(days: 1));
        break;
      case DateRangePreset.thisMonth:
        start = DateTime(today.year, today.month, 1);
        end = today;
        break;
      case DateRangePreset.lastMonth:
        final thisMonthStart = DateTime(today.year, today.month, 1);
        final lastMonthEnd = thisMonthStart.subtract(const Duration(days: 1));
        start = DateTime(lastMonthEnd.year, lastMonthEnd.month, 1);
        end = lastMonthEnd;
        break;
      case DateRangePreset.thisYear:
        start = DateTime(today.year, 1, 1);
        end = today;
        break;
      case DateRangePreset.custom:
        // Will open custom date picker
        break;
    }

    if (start != null && end != null) {
      _updateDateRange(start, end);
    }
  }

  Future<void> _selectCustomRange() async {
    if (!widget.allowCustomRange) return;

    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _startDate != null && _endDate != null
          ? DateTimeRange(start: _startDate!, end: _endDate!)
          : null,
      saveText: 'Done',
      locale: const Locale('en', 'GB'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF1B17FF),
              onPrimary: Colors.white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedPreset = DateRangePreset.custom;
      });
      _updateDateRange(picked.start, picked.end);
    }
  }

  void _updateDateRange(DateTime start, DateTime end) {
    // Validate range
    if (start.isAfter(end)) {
      final temp = start;
      start = end;
      end = temp;
    }

    final daysInRange = end.difference(start).inDays;
    if (daysInRange > widget.maxDaysRange) {
      _showValidationError(
        'Range too large',
        'Please select a range within ${widget.maxDaysRange ~/ 365} years',
      );
      return;
    }

    setState(() {
      _startDate = start;
      _endDate = end;
    });

    widget.onDateRangeChanged(start, end);
  }

  void _clearRange() {
    setState(() {
      _startDate = null;
      _endDate = null;
      _selectedPreset = null;
    });
    widget.onDateRangeChanged(null, null);
  }

  void _showValidationError(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectivePresets = widget.presets ?? DateRangePreset.values;

    return Container(
      padding: widget.padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: widget.compactMode ? AppTheme.shadowLow : AppTheme.shadowMedium,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Date Range',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (_startDate != null || _endDate != null)
                TextButton.icon(
                  onPressed: _clearRange,
                  icon: const Icon(Icons.clear, size: 16),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
            ],
          ),

          const SizedBox(height: 12),

          // Selected range display
          if (_startDate != null || _endDate != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF1B17FF).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1B17FF).withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.date_range, color: Color(0xFF1B17FF)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _formatSelectedRange(),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1B17FF),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Preset buttons
          if (!widget.compactMode) ...[
            Text(
              'Quick Select',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: effectivePresets.where((preset) => preset != DateRangePreset.custom).map((preset) {
                return _buildPresetChip(preset);
              }).toList(),
            ),
            const SizedBox(height: 12),
            if (widget.allowCustomRange)
              OutlinedButton.icon(
                onPressed: _selectCustomRange,
                icon: const Icon(Icons.event, size: 18),
                label: const Text('Custom Range'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1B17FF),
                  side: const BorderSide(color: Color(0xFF1B17FF)),
                ),
              ),
          ] else ...[
            // Compact mode - horizontal scrollable presets
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: effectivePresets.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final preset = effectivePresets[index];
                  return _buildCompactPresetChip(preset);
                },
              ),
            ),
          ],
        ],
      ),
    ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.1, duration: 300.ms);
  }

  String _formatSelectedRange() {
    if (_startDate == null && _endDate == null) {
      return 'No range selected';
    }

    if (_isSameDay(_startDate!, _endDate!)) {
      return date_utils.AppDateUtils.formatDisplay(_startDate!);
    }

    return '${date_utils.AppDateUtils.formatDisplay(_startDate!)} - ${date_utils.AppDateUtils.formatDisplay(_endDate!)}';
  }

  Widget _buildPresetChip(DateRangePreset preset) {
    final isSelected = _selectedPreset == preset;

    return FilterChip(
      label: Text(_getPresetLabel(preset)),
      selected: isSelected,
      onSelected: (_) => _selectPreset(preset),
      selectedColor: const Color(0xFF1B17FF).withOpacity(0.15),
      backgroundColor: Colors.grey.shade100,
      checkmarkColor: const Color(0xFF1B17FF),
      labelStyle: TextStyle(
        color: isSelected ? const Color(0xFF1B17FF) : Colors.grey.shade700,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? const Color(0xFF1B17FF) : Colors.grey.shade300,
      ),
    );
  }

  Widget _buildCompactPresetChip(DateRangePreset preset) {
    final isSelected = _selectedPreset == preset;

    return InkWell(
      onTap: preset == DateRangePreset.custom
          ? _selectCustomRange
          : () => _selectPreset(preset),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF1B17FF)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? const Color(0xFF1B17FF) : Colors.grey.shade300,
          ),
        ),
        child: Text(
          _getPresetLabel(preset),
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey.shade700,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  String _getPresetLabel(DateRangePreset preset) {
    switch (preset) {
      case DateRangePreset.today:
        return 'Today';
      case DateRangePreset.yesterday:
        return 'Yesterday';
      case DateRangePreset.thisWeek:
        return 'This Week';
      case DateRangePreset.lastWeek:
        return 'Last Week';
      case DateRangePreset.thisMonth:
        return 'This Month';
      case DateRangePreset.lastMonth:
        return 'Last Month';
      case DateRangePreset.thisYear:
        return 'This Year';
      case DateRangePreset.custom:
        return 'Custom';
    }
  }
}

enum DateRangePreset {
  today,
  yesterday,
  thisWeek,
  lastWeek,
  thisMonth,
  lastMonth,
  thisYear,
  custom,
}