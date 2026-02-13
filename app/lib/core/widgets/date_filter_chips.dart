import 'package:flutter/material.dart';
import 'package:salon_management/core/theme/app_theme.dart';
import 'package:salon_management/core/utils/date_filter.dart';

/// Horizontal chips for date filter presets (All, Today, Week, Month, Custom).
class DateFilterChips extends StatelessWidget {
  const DateFilterChips({
    super.key,
    required this.preset,
    required this.rangeLabel,
    required this.onPreset,
  });

  final DateFilterPreset preset;
  final String rangeLabel;
  final void Function(DateFilterPreset) onPreset;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        children: [
          _chip(DateFilterPreset.all, 'All'),
          const SizedBox(width: 8),
          _chip(DateFilterPreset.today, 'Today'),
          const SizedBox(width: 8),
          _chip(DateFilterPreset.thisWeek, 'Week'),
          const SizedBox(width: 8),
          _chip(DateFilterPreset.thisMonth, 'Month'),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => onPreset(DateFilterPreset.custom),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: preset == DateFilterPreset.custom ? AppColors.primaryLight : AppColors.surfaceVariant,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 16,
                    color: preset == DateFilterPreset.custom ? AppColors.primaryDark : AppColors.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    preset == DateFilterPreset.custom ? rangeLabel : 'Custom',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: preset == DateFilterPreset.custom ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(DateFilterPreset p, String label) {
    final selected = preset == p;
    return GestureDetector(
      onTap: () => onPreset(p),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryLight : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 13, fontWeight: selected ? FontWeight.w600 : FontWeight.w500),
        ),
      ),
    );
  }
}
