import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:salon_management/core/api/api_client.dart';
import 'package:salon_management/core/theme/app_theme.dart';
import 'package:salon_management/core/utils/date_filter.dart';
import 'package:salon_management/core/widgets/date_filter_chips.dart';

const _pageSize = 20;

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<dynamic> _sales = [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  DateFilterPreset _preset = DateFilterPreset.all;
  DateTime? _customFrom;
  DateTime? _customTo;

  DateFilterRange get _range =>
      dateFilterToRange(_preset, customFrom: _customFrom, customTo: _customTo);

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = true}) async {
    if (reset) setState(() { _loading = true; _error = null; _sales = []; _total = 0; });
    final range = _range;
    try {
      final api = ApiClient();
      final q = <String>[];
      if (range.from != null) q.add('from=${Uri.encodeComponent(range.from!.toUtc().toIso8601String())}');
      if (range.to != null) q.add('to=${Uri.encodeComponent(range.to!.toUtc().toIso8601String())}');
      q.add('limit=$_pageSize');
      q.add('offset=0');
      final res = await api.get('/sales?${q.join('&')}');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        final total = data['total'] is int ? data['total'] as int : (data['total'] is num ? (data['total'] as num).toInt() : 0);
        if (mounted) setState(() { _sales = items; _total = total; });
      } else {
        if (mounted) setState(() => _error = 'Failed to load');
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || _sales.length >= _total || _sales.isEmpty) return;
    setState(() => _loadingMore = true);
    final range = _range;
    try {
      final api = ApiClient();
      final q = <String>[];
      if (range.from != null) q.add('from=${Uri.encodeComponent(range.from!.toUtc().toIso8601String())}');
      if (range.to != null) q.add('to=${Uri.encodeComponent(range.to!.toUtc().toIso8601String())}');
      q.add('limit=$_pageSize');
      q.add('offset=${_sales.length}');
      final res = await api.get('/sales?${q.join('&')}');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        final items = data['items'] as List<dynamic>? ?? [];
        if (mounted) setState(() { _sales = [..._sales, ...items]; _loadingMore = false; });
      } else {
        if (mounted) setState(() => _loadingMore = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  static String _fmtDate(String? raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      return DateFormat('d MMM, h:mm a').format(dt);
    } catch (_) {
      return raw;
    }
  }

  static String _methodLabel(String raw) {
    switch (raw) {
      case 'pochi_la_biashara': return 'Pochi la Biashara';
      case 'mpesa': return 'M-Pesa';
      case 'cash': return 'Cash';
      case 'card': return 'Card';
      default: return raw;
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final start = _customFrom ?? now.subtract(const Duration(days: 7));
    final end = _customTo ?? now;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 2),
      lastDate: now,
      initialDateRange: DateTimeRange(
        start: DateTime(start.year, start.month, start.day),
        end: DateTime(end.year, end.month, end.day),
      ),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(colorScheme: Theme.of(context).colorScheme.copyWith(primary: AppColors.primary)),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        _customFrom = DateTime(picked.start.year, picked.start.month, picked.start.day);
        _customTo = DateTime(picked.end.year, picked.end.month, picked.end.day).add(const Duration(days: 1)).subtract(const Duration(milliseconds: 1));
        _preset = DateFilterPreset.custom;
      });
      _load(reset: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          DateFilterChips(
            preset: _preset,
            rangeLabel: _range.label,
            onPreset: (p) {
              setState(() => _preset = p);
              if (p == DateFilterPreset.custom) {
                _pickCustomRange();
              } else {
                _load(reset: true);
              }
            },
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () => _load(reset: true),
              child: _loading && _sales.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.error)))
                      : _sales.isEmpty
                          ? _EmptyState(
                              icon: Icons.point_of_sale,
                              message: 'No sales in this period',
                              hint: 'Tap + to add a sale, or change filter',
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                              itemCount: _sales.length + (_sales.length < _total ? 1 : 0),
                              itemBuilder: (context, i) {
                                if (i == _sales.length) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    child: Center(
                                      child: _loadingMore
                                          ? const SizedBox(height: 32, width: 32, child: CircularProgressIndicator(strokeWidth: 2))
                                          : TextButton.icon(
                                              onPressed: _loadMore,
                                              icon: const Icon(Icons.add_circle_outline, size: 18),
                                              label: Text('Load more (${_sales.length} of $_total)'),
                                            ),
                                    ),
                                  );
                                }
                                final s = _sales[i] as Map<String, dynamic>;
                                final amount = (s['amount'] is num)
                                    ? (s['amount'] as num).toDouble()
                                    : double.tryParse(s['amount']?.toString() ?? '') ?? 0;
                                final service = s['service'] as Map<String, dynamic>?;
                                final serviceName = service?['name']?.toString() ?? 'Sale';
                                final methodRaw = s['paymentMethod']?.toString() ?? '';
                                final date = _fmtDate(s['createdAt']?.toString());

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: AppColors.card,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(color: AppColors.divider),
                                    ),
                                    child: Row(
                                      children: [
                                        Container(
                                          width: 42,
                                          height: 42,
                                          decoration: BoxDecoration(
                                            color: AppColors.successLight,
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: const Icon(Icons.arrow_upward_rounded, color: AppColors.success, size: 20),
                                        ),
                                        const SizedBox(width: 14),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(serviceName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                                              const SizedBox(height: 2),
                                              Text('${_methodLabel(methodRaw)}  ·  $date',
                                                  style: TextStyle(fontSize: 12, color: AppColors.onSurfaceVariant)),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '+ ${NumberFormat.currency(symbol: 'KES ', decimalDigits: 0).format(amount)}',
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.success),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
          ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.icon, required this.message, required this.hint});
  final IconData icon;
  final String message;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return ListView(
      children: [
        const SizedBox(height: 60),
        Center(
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 40, color: AppColors.primary),
          ),
        ),
        const SizedBox(height: 20),
        Center(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16))),
        const SizedBox(height: 6),
        Center(child: Text(hint, style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant))),
      ],
    );
  }
}
