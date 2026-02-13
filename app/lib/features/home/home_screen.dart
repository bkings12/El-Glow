import 'dart:convert';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:salon_management/core/api/api_client.dart';
import 'package:salon_management/core/theme/app_theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _ServiceStat {
  _ServiceStat({required this.serviceId, required this.serviceName, required this.count, required this.revenue});
  final String serviceId;
  final String serviceName;
  final int count;
  final double revenue;
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _summary;
  List<_ServiceStat> _serviceStats = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = ApiClient();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final homeRes = await api.get('/reports/home');
      final servicesRes = await api.get('/reports/services');
      if (mounted) {
        if (homeRes.statusCode == 200 && homeRes.body.isNotEmpty) {
          final data = jsonDecode(homeRes.body) as Map<String, dynamic>;
          setState(() => _summary = data);
        } else {
          setState(() => _error = 'Failed to load');
        }
        if (servicesRes.statusCode == 200 && servicesRes.body.isNotEmpty) {
          final list = jsonDecode(servicesRes.body) as List<dynamic>;
          final stats = list.map((e) {
            final m = e as Map<String, dynamic>;
            final v = (String k) => m[k] ?? m[k.toLowerCase()];
            return _ServiceStat(
              serviceId: v('serviceId')?.toString() ?? '',
              serviceName: v('serviceName')?.toString() ?? 'Other',
              count: (v('count') is num) ? (v('count') as num).toInt() : int.tryParse(v('count')?.toString() ?? '') ?? 0,
              revenue: (v('revenue') is num) ? (v('revenue') as num).toDouble() : double.tryParse(v('revenue')?.toString() ?? '') ?? 0,
            );
          }).toList();
          setState(() => _serviceStats = stats);
        } else {
          setState(() => _serviceStats = []);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _fmt(num? v) =>
      NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(v ?? 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: _loading && _summary == null
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_error != null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_error!,
                            style: const TextStyle(
                                color: AppColors.error, fontSize: 13)),
                      ),

                    // ── Today summary cards ──
                    Text("Today's overview",
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(letterSpacing: 0.5)),
                    const SizedBox(height: 12),
                    _GradientCard(
                      gradient: AppColors.primaryGradient,
                      icon: Icons.trending_up_rounded,
                      title: 'Income',
                      value: _fmt(_summary?['todayIncome']),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniCard(
                            icon: Icons.arrow_downward_rounded,
                            iconBg: AppColors.errorLight,
                            iconColor: AppColors.error,
                            title: 'Expenses',
                            value: _fmt(_summary?['todayExpenses']),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _MiniCard(
                            icon: Icons.star_rounded,
                            iconBg: AppColors.successLight,
                            iconColor: AppColors.success,
                            title: 'Profit',
                            value: _fmt(_summary?['todayProfit']),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    // ── Quick actions ──
                    Text('Quick actions',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(letterSpacing: 0.5)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.add_circle_outline_rounded,
                            label: 'New Sale',
                            gradient: AppColors.primaryGradient,
                            onTap: () async {
                              await context.push('/sales/add');
                              if (mounted) _load();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.receipt_long_outlined,
                            label: 'Expense',
                            gradient: AppColors.warmGradient,
                            textColor: AppColors.primaryDark,
                            onTap: () async {
                              await context.push('/expenses/add');
                              if (mounted) _load();
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _ActionTile(
                            icon: Icons.shopping_bag_outlined,
                            label: 'Purchase',
                            gradient: AppColors.goldGradient,
                            textColor: Colors.white,
                            onTap: () async {
                              await context.push('/purchases/add');
                              if (mounted) _load();
                            },
                          ),
                        ),
                      ],
                    ),

                    // ── Service performance (charts) ──
                    const SizedBox(height: 28),
                    Text('Service performance',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(letterSpacing: 0.5)),
                    Text('This month',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.onSurfaceVariant)),
                    const SizedBox(height: 12),
                    if (_serviceStats.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          children: [
                            Icon(Icons.pie_chart_outline_rounded, size: 40, color: AppColors.subtle),
                            const SizedBox(height: 8),
                            Text('No sales by service yet',
                                style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant)),
                            const SizedBox(height: 4),
                            Text('Add sales with a service to see charts',
                                style: TextStyle(fontSize: 12, color: AppColors.subtle)),
                          ],
                        ),
                      )
                    else ...[
                      _ServiceChartsSection(stats: _serviceStats),
                      const SizedBox(height: 12),
                      _TopServicesList(stats: _serviceStats),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

// ── Gradient hero card (income) ──
class _GradientCard extends StatelessWidget {
  const _GradientCard({
    required this.gradient,
    required this.icon,
    required this.title,
    required this.value,
  });

  final LinearGradient gradient;
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.2),
              blurRadius: 16,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      fontWeight: FontWeight.w500)),
              const SizedBox(height: 2),
              Text(value,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Mini stat card (expenses / profit) ──
class _MiniCard extends StatelessWidget {
  const _MiniCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.value,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 16),
          ),
          const SizedBox(height: 10),
          Text(title,
              style: TextStyle(
                  fontSize: 12,
                  color: AppColors.onSurfaceVariant,
                  fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

// ── Action tile ──
class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.gradient,
    required this.onTap,
    this.textColor = Colors.white,
  });

  final IconData icon;
  final String label;
  final LinearGradient gradient;
  final VoidCallback onTap;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 8),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Icon(icon, color: textColor, size: 28),
            const SizedBox(height: 8),
            Text(label,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

// ── Chart colors for pie (revenue by service) ──
const _chartColors = [
  AppColors.primary,
  AppColors.accent,
  AppColors.success,
  AppColors.info,
  AppColors.primaryDark,
  AppColors.warning,
];

// ── Pie chart + legend ──
class _ServiceChartsSection extends StatelessWidget {
  const _ServiceChartsSection({required this.stats});
  final List<_ServiceStat> stats;

  static String _fmt(num v) => NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(v);

  @override
  Widget build(BuildContext context) {
    final total = stats.fold<double>(0, (s, e) => s + e.revenue);
    if (total <= 0) {
      return const SizedBox.shrink();
    }
    final sections = stats.asMap().entries.map((e) {
      final i = e.key;
      final s = e.value;
      final color = _chartColors[i % _chartColors.length];
      return PieChartSectionData(
        value: s.revenue,
        title: '',
        color: color,
        radius: 44,
        showTitle: false,
      );
    }).toList();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            height: 140,
            child: PieChart(
              PieChartData(
                sections: sections,
                sectionsSpace: 2,
                centerSpaceRadius: 24,
                pieTouchData: PieTouchData(enabled: false),
              ),
              duration: const Duration(milliseconds: 300),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: stats.take(5).toList().asMap().entries.map((e) {
                final i = e.key;
                final s = e.value;
                final color = _chartColors[i % _chartColors.length];
                final pct = total > 0 ? (s.revenue / total * 100).round() : 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.serviceName,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text('$pct%', style: TextStyle(fontSize: 11, color: AppColors.onSurfaceVariant)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Top services list (name, count, revenue) ──
class _TopServicesList extends StatelessWidget {
  const _TopServicesList({required this.stats});
  final List<_ServiceStat> stats;

  static String _fmt(num v) => NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(v);

  @override
  Widget build(BuildContext context) {
    final top = stats.take(5).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          ...top.asMap().entries.map((e) {
            final i = e.key;
            final s = e.value;
            final isLast = i == top.length - 1;
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Text(
                        '${i + 1}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.serviceName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            Text('${s.count} sale${s.count == 1 ? '' : 's'}', style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                          ],
                        ),
                      ),
                      Text(_fmt(s.revenue), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.success)),
                    ],
                  ),
                ),
                if (!isLast) Divider(height: 1, color: AppColors.divider, indent: 44),
              ],
            );
          }),
        ],
      ),
    );
  }
}
