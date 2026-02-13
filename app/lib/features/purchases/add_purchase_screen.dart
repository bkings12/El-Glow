import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:salon_management/core/api/api_client.dart';
import 'package:salon_management/core/theme/app_theme.dart';

class AddPurchaseScreen extends StatefulWidget {
  const AddPurchaseScreen({super.key});

  @override
  State<AddPurchaseScreen> createState() => _AddPurchaseScreenState();
}

class _AddPurchaseScreenState extends State<AddPurchaseScreen> {
  List<Map<String, dynamic>> _categories = [];
  String? _selectedItemName;
  final _quantityController = TextEditingController(text: '1');
  final _totalController = TextEditingController();
  bool _loading = false;
  bool _categoriesLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    try {
      final api = ApiClient();
      final res = await api.get('/purchase-categories');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final list = jsonDecode(res.body) as List<dynamic>;
        if (mounted) setState(() => _categories = list.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (_) {}
    if (mounted) setState(() => _categoriesLoading = false);
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _totalController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final item = _selectedItemName?.trim() ?? '';
    final quantity = int.tryParse(_quantityController.text.trim()) ?? 1;
    final total = double.tryParse(_totalController.text.trim());
    if (item.isEmpty) { setState(() => _error = 'Select an item'); return; }
    if (total == null || total < 0) { setState(() => _error = 'Enter total cost'); return; }
    setState(() { _error = null; _loading = true; });
    try {
      final api = ApiClient();
      final res = await api.post('/purchases', body: {
        'item': item,
        'quantity': quantity,
        'totalCost': total,
      });
      if (res.statusCode != 200 && res.statusCode != 201) throw Exception(res.body);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Purchase saved')));
        context.pop(true);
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
      appBar: AppBar(title: const Text('Add Purchase')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_categoriesLoading)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator())),

            if (!_categoriesLoading && _categories.isEmpty)
              _HintCard(
                icon: Icons.shopping_bag_outlined,
                title: 'No purchase categories yet',
                subtitle: 'Add categories in Settings (e.g. Nail polish, Cotton) so you can select them here.',
                actionLabel: 'Open settings',
                onAction: () async {
                  await context.push('/settings/categories');
                  if (mounted) _loadCategories();
                },
              ),

            if (!_categoriesLoading && _categories.isNotEmpty) ...[
              _SectionLabel('Item'),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _selectedItemName,
                decoration: const InputDecoration(
                  labelText: 'Select item',
                  prefixIcon: Icon(Icons.shopping_bag_outlined, size: 20),
                ),
                items: _categories.map((c) {
                  final name = c['name']?.toString() ?? '';
                  return DropdownMenuItem(value: name, child: Text(name));
                }).toList(),
                onChanged: (v) => setState(() => _selectedItemName = v),
              ),
              const SizedBox(height: 20),
            ],

            _SectionLabel('Quantity'),
            const SizedBox(height: 10),
            TextField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Quantity',
                prefixIcon: Icon(Icons.tag_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 20),

            _SectionLabel('Total cost'),
            const SizedBox(height: 10),
            TextField(
              controller: _totalController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total cost (KES)',
                prefixIcon: Icon(Icons.payments_outlined, size: 20),
              ),
            ),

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
              onPressed: (_loading || _categories.isEmpty) ? null : _submit,
              child: _loading
                  ? const SizedBox(height: 22, width: 22, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Save Purchase'),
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
