import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:salon_management/core/api/api_client.dart';
import 'package:salon_management/core/theme/app_theme.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  Map<String, dynamic>? _summary;
  bool _loading = true;
  String? _error;
  DateTime _reportDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final api = ApiClient();
      final dateStr = DateFormat('yyyy-MM-dd').format(_reportDate);
      final dailyRes = await api.get('/reports/profit/daily?date=${Uri.encodeComponent(dateStr)}');
      final weeklyRes = await api.get('/reports/profit/weekly?date=${Uri.encodeComponent(dateStr)}');
      final monthlyRes = await api.get('/reports/profit/monthly?date=${Uri.encodeComponent(dateStr)}');

      if (dailyRes.statusCode != 200 || weeklyRes.statusCode != 200 || monthlyRes.statusCode != 200) {
        if (mounted) setState(() => _error = 'Failed to load reports');
        return;
      }
      final daily = jsonDecode(dailyRes.body) as Map<String, dynamic>?;
      final weekly = jsonDecode(weeklyRes.body) as Map<String, dynamic>?;
      final monthly = jsonDecode(monthlyRes.body) as Map<String, dynamic>?;
      if (mounted) {
        setState(() {
          _summary = {
            'dailyProfit': daily,
            'weeklyProfit': weekly,
            'monthlyProfit': monthly,
          };
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _reportDate,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.primary)),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _reportDate = picked);
      _load();
    }
  }

  static String _fmt(num? v) =>
      NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(v ?? 0);

  @override
  Widget build(BuildContext context) {
    final isToday = _reportDate.year == DateTime.now().year &&
        _reportDate.month == DateTime.now().month &&
        _reportDate.day == DateTime.now().day;
    final dateLabel = isToday ? 'Today' : DateFormat('EEE, d MMM yyyy').format(_reportDate);

    return Scaffold(
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Row(
              children: [
                Text('Report for ', style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(dateLabel, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        const SizedBox(width: 6),
                        const Icon(Icons.calendar_today_rounded, size: 16, color: AppColors.primaryDark),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: _loading && _summary == null
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.error)))
                      : SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _PeriodSection(
                                label: 'Daily',
                                sublabel: isToday ? 'Today' : DateFormat('d MMM').format(_reportDate),
                                icon: Icons.today_rounded,
                                color: AppColors.primary,
                                bgColor: AppColors.primaryLight,
                                data: _summary?['dailyProfit'],
                              ),
                              const SizedBox(height: 12),
                              _PeriodSection(
                                label: 'Weekly',
                                sublabel: _weekRangeLabel(),
                                icon: Icons.date_range_rounded,
                                color: AppColors.accent,
                                bgColor: AppColors.accentLight,
                                data: _summary?['weeklyProfit'],
                              ),
                              const SizedBox(height: 12),
                              _PeriodSection(
                                label: 'Monthly',
                                sublabel: DateFormat('MMMM yyyy').format(_reportDate),
                                icon: Icons.calendar_month_rounded,
                                color: AppColors.info,
                                bgColor: AppColors.infoLight,
                                data: _summary?['monthlyProfit'],
                              ),
                            ],
                          ),
                        ),
            ),
          ),
        ],
      ),
    );
  }

  String _weekRangeLabel() {
    final weekday = _reportDate.weekday;
    final start = DateTime(_reportDate.year, _reportDate.month, _reportDate.day).subtract(Duration(days: weekday - 1));
    final end = start.add(const Duration(days: 6));
    return '${DateFormat('d MMM').format(start)} – ${DateFormat('d MMM').format(end)}';
  }
}

class _PeriodSection extends StatelessWidget {
  const _PeriodSection({
    required this.label,
    this.sublabel,
    required this.icon,
    required this.color,
    required this.bgColor,
    this.data,
  });

  final String label;
  final String? sublabel;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final dynamic data;

  static String _fmt(num? v) =>
      NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(v ?? 0);

  num? _num(dynamic v) {
    if (v is num) return v;
    return double.tryParse(v?.toString() ?? '');
  }

  @override
  Widget build(BuildContext context) {
    final map = data is Map<String, dynamic> ? data as Map<String, dynamic> : null;
    final income = _num(map?['income']);
    final expenses = _num(map?['expenses']);
    final purchases = _num(map?['purchases']);
    final profit = _num(map?['profit']);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor.withValues(alpha: 0.4),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: color)),
                    if (sublabel != null)
                      Text(sublabel!, style: TextStyle(fontSize: 12, color: color.withValues(alpha: 0.8))),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                _DataRow(label: 'Income', value: _fmt(income), color: AppColors.success),
                const SizedBox(height: 8),
                _DataRow(label: 'Expenses', value: _fmt(expenses), color: AppColors.error),
                const SizedBox(height: 8),
                _DataRow(label: 'Purchases', value: _fmt(purchases), color: AppColors.accent),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Divider(height: 1, color: AppColors.divider),
                ),
                _DataRow(
                  label: 'Profit',
                  value: _fmt(profit),
                  color: (profit ?? 0) >= 0 ? AppColors.primary : AppColors.error,
                  bold: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DataRow extends StatelessWidget {
  const _DataRow({required this.label, required this.value, this.color, this.bold = false});
  final String label;
  final String value;
  final Color? color;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)),
        Text(value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              fontSize: bold ? 16 : 14,
              color: color,
            )),
      ],
    );
  }
}
