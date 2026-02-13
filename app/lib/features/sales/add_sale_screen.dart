import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:salon_management/core/api/api_client.dart';
import 'package:salon_management/core/theme/app_theme.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({super.key});

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  List<Map<String, dynamic>> _services = [];
  String? _selectedServiceId;
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  String _paymentMethod = 'cash';
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    try {
      final api = ApiClient();
      final res = await api.get('/services');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (mounted) setState(() => _services = list.map((e) => Map<String, dynamic>.from(e as Map<String, dynamic>)).toList());
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _selectService(Map<String, dynamic> s) {
    setState(() {
      _selectedServiceId = s['id'] as String?;
      final price = s['price'];
      _amountController.text = price is num ? price.toStringAsFixed(0) : price?.toString() ?? '';
    });
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter amount');
      return;
    }
    if (_paymentMethod == 'mpesa') {
      final phone = _phoneController.text.trim();
      if (phone.isEmpty) {
        setState(() => _error = 'Enter customer phone for M-Pesa STK');
        return;
      }
    }
    setState(() { _error = null; _loading = true; });
    try {
      final api = ApiClient();
      if (_paymentMethod == 'mpesa') {
        final res = await api.post('/sales/mpesa', body: {
          'amount': amount,
          'phone': _phoneController.text.trim(),
          if (_selectedServiceId != null) 'serviceId': _selectedServiceId,
        });
        if (res.statusCode != 200 && res.statusCode != 201) throw Exception(res.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('M-Pesa prompt sent to customer')));
          context.pop(true);
        }
      } else {
        final res = await api.post('/sales', body: {
          'amount': amount,
          if (_selectedServiceId != null) 'serviceId': _selectedServiceId,
          'paymentMethod': _paymentMethod,
        });
        if (res.statusCode != 200 && res.statusCode != 201) throw Exception(res.body);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Sale recorded')));
          context.pop(true);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Sale')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Services ──
            if (_services.isNotEmpty) ...[
              _SectionLabel('Select service'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _services.map((s) {
                  final id = s['id'] as String?;
                  final name = s['name']?.toString() ?? '';
                  final price = s['price'];
                  final isSelected = _selectedServiceId == id;
                  return ChoiceChip(
                    label: Text('$name  ·  KES ${price is num ? price.toStringAsFixed(0) : price}'),
                    selected: isSelected,
                    onSelected: (_) => _selectService(s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ] else ...[
              _HintCard(
                icon: Icons.room_service_outlined,
                title: 'No services yet',
                subtitle: 'Add services in Settings so you can select them here.',
                actionLabel: 'Open settings',
                onAction: () async {
                  await context.push('/settings/categories');
                  if (mounted) _loadServices();
                },
              ),
              const SizedBox(height: 20),
            ],

            // ── Amount ──
            _SectionLabel('Amount'),
            const SizedBox(height: 10),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Amount (KES)',
                prefixIcon: Icon(Icons.payments_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 24),

            // ── Payment method ──
            _SectionLabel('Payment method'),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'cash', label: Text('Cash'), icon: Icon(Icons.payments_rounded, size: 18)),
                ButtonSegment(value: 'mpesa', label: Text('M-Pesa'), icon: Icon(Icons.phone_android_rounded, size: 18)),
                ButtonSegment(value: 'pochi_la_biashara', label: Text('Pochi'), icon: Icon(Icons.store_rounded, size: 18)),
              ],
              selected: {_paymentMethod},
              onSelectionChanged: (Set<String> s) => setState(() => _paymentMethod = s.first),
            ),
            if (_paymentMethod == 'mpesa') ...[
              const SizedBox(height: 14),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Customer phone',
                  hintText: 'For STK push prompt',
                  prefixIcon: Icon(Icons.phone_outlined, size: 20),
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13)),
              ),
            ],
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save Sale'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(text,
        style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13,
            color: AppColors.onSurfaceVariant,
            letterSpacing: 0.3));
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            ],
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: TextStyle(fontSize: 13, color: AppColors.onSurfaceVariant)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onAction,
            icon: const Icon(Icons.settings_rounded, size: 16),
            label: Text(actionLabel),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              textStyle: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
