import 'package:intl/intl.dart';

/// Preset for list date filters.
enum DateFilterPreset {
  all,
  today,
  thisWeek,
  thisMonth,
  custom,
}

/// Result of a date filter: optional [from]/[to] and a [label] for UI.
class DateFilterRange {
  const DateFilterRange({this.from, this.to, this.label = 'All time'});
  final DateTime? from;
  final DateTime? to;
  final String label;
}

/// Compute range and label for a preset. For [DateFilterPreset.custom], pass [customFrom]/[customTo].
DateFilterRange dateFilterToRange(
  DateFilterPreset preset, {
  DateTime? customFrom,
  DateTime? customTo,
}) {
  switch (preset) {
    case DateFilterPreset.all:
      return const DateFilterRange(label: 'All time');
    case DateFilterPreset.today:
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, now.day);
      final end = start.add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));
      return DateFilterRange(from: start, to: end, label: 'Today');
    case DateFilterPreset.thisWeek:
      final now = DateTime.now();
      final weekday = now.weekday;
      final start = DateTime(now.year, now.month, now.day).subtract(Duration(days: weekday - 1));
      final end = start.add(const Duration(days: 7)).subtract(const Duration(milliseconds: 1));
      return DateFilterRange(from: start, to: end, label: 'This week');
    case DateFilterPreset.thisMonth:
      final now = DateTime.now();
      final start = DateTime(now.year, now.month, 1);
      final end = DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1));
      return DateFilterRange(from: start, to: end, label: 'This month');
    case DateFilterPreset.custom:
      final from = customFrom;
      final to = customTo;
      String label = 'Custom';
      if (from != null && to != null) {
        label = '${DateFormat('d MMM').format(from)} – ${DateFormat('d MMM').format(to)}';
      } else if (from != null) {
        label = 'From ${DateFormat('d MMM').format(from)}';
      } else if (to != null) {
        label = 'Until ${DateFormat('d MMM').format(to)}';
      }
      return DateFilterRange(from: from, to: to, label: label);
  }
}

extension DateFilterPresetX on DateFilterPreset {
  String get shortLabel {
    switch (this) {
      case DateFilterPreset.all:
        return 'All';
      case DateFilterPreset.today:
        return 'Today';
      case DateFilterPreset.thisWeek:
        return 'Week';
      case DateFilterPreset.thisMonth:
        return 'Month';
      case DateFilterPreset.custom:
        return 'Custom';
    }
  }
}
