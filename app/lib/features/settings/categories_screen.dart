import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:salon_management/core/api/api_client.dart';

/// Manage Services (for sales), Expense categories, and Purchase categories.
class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Categories & services'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Services', icon: Icon(Icons.room_service)),
              Tab(text: 'Expense categories', icon: Icon(Icons.receipt_long)),
              Tab(text: 'Purchase categories', icon: Icon(Icons.shopping_cart)),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _ServicesList(),
            _ExpenseCategoriesList(),
            _PurchaseCategoriesList(),
          ],
        ),
      ),
    );
  }
}

class _ServicesList extends StatefulWidget {
  const _ServicesList();

  @override
  State<_ServicesList> createState() => _ServicesListState();
}

class _ServicesListState extends State<_ServicesList> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ApiClient();
      final res = await api.get('/services');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final list = jsonDecode(res.body) as List<dynamic>;
        setState(() => _items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      } else {
        setState(() => _items = []);
      }
    } catch (_) {
      setState(() => _items = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final name = await _showNamePriceDialog(context, name: '', price: 0);
    if (name == null || !mounted) return;
    try {
      final api = ApiClient();
      await api.post('/services', body: {'name': name.name, 'price': name.price});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final id = item['id'] as String?;
    final name = item['name']?.toString() ?? '';
    final price = (item['price'] is num) ? (item['price'] as num).toDouble() : 0.0;
    final result = await _showNamePriceDialog(context, name: name, price: price);
    if (result == null || id == null || !mounted) return;
    try {
      final api = ApiClient();
      await api.patch('/services/$id', body: {'name': result.name, 'price': result.price});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete service?'),
        content: Text('Delete "${item['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final api = ApiClient();
      await api.delete('/services/${item['id']}');
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Add service'),
            ),
          );
        }
        final item = _items[i - 1];
        final price = item['price'];
        final priceStr = price is num ? 'KES ${price.toStringAsFixed(0)}' : 'KES $price';
        return Card(
          child: ListTile(
            title: Text(item['name']?.toString() ?? ''),
            subtitle: Text(priceStr),
            trailing: PopupMenuButton(
              itemBuilder: (c) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              onSelected: (v) {
                if (v == 'edit') _edit(item);
                if (v == 'delete') _delete(item);
              },
            ),
            onTap: () => _edit(item),
          ),
        );
      },
    );
  }
}

class _ExpenseCategoriesList extends StatefulWidget {
  const _ExpenseCategoriesList();

  @override
  State<_ExpenseCategoriesList> createState() => _ExpenseCategoriesListState();
}

class _ExpenseCategoriesListState extends State<_ExpenseCategoriesList> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ApiClient();
      final res = await api.get('/expense-categories');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final list = jsonDecode(res.body) as List<dynamic>;
        setState(() => _items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      } else {
        setState(() => _items = []);
      }
    } catch (_) {
      setState(() => _items = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final name = await _showNameDialog(context, hint: 'e.g. Rent, Utilities');
    if (name == null || name.isEmpty || !mounted) return;
    try {
      final api = ApiClient();
      await api.post('/expense-categories', body: {'name': name});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final name = await _showNameDialog(context, initial: item['name']?.toString() ?? '');
    if (name == null || !mounted) return;
    try {
      final api = ApiClient();
      await api.patch('/expense-categories/${item['id']}', body: {'name': name});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('Delete "${item['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final api = ApiClient();
      await api.delete('/expense-categories/${item['id']}');
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Add expense category'),
            ),
          );
        }
        final item = _items[i - 1];
        return Card(
          child: ListTile(
            title: Text(item['name']?.toString() ?? ''),
            trailing: PopupMenuButton(
              itemBuilder: (c) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              onSelected: (v) {
                if (v == 'edit') _edit(item);
                if (v == 'delete') _delete(item);
              },
            ),
            onTap: () => _edit(item),
          ),
        );
      },
    );
  }
}

class _PurchaseCategoriesList extends StatefulWidget {
  const _PurchaseCategoriesList();

  @override
  State<_PurchaseCategoriesList> createState() => _PurchaseCategoriesListState();
}

class _PurchaseCategoriesListState extends State<_PurchaseCategoriesList> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final api = ApiClient();
      final res = await api.get('/purchase-categories');
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final list = jsonDecode(res.body) as List<dynamic>;
        setState(() => _items = list.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      } else {
        setState(() => _items = []);
      }
    } catch (_) {
      setState(() => _items = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _add() async {
    final name = await _showNameDialog(context, hint: 'e.g. Nail polish, Cotton');
    if (name == null || name.isEmpty || !mounted) return;
    try {
      final api = ApiClient();
      await api.post('/purchase-categories', body: {'name': name});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _edit(Map<String, dynamic> item) async {
    final name = await _showNameDialog(context, initial: item['name']?.toString() ?? '');
    if (name == null || !mounted) return;
    try {
      final api = ApiClient();
      await api.patch('/purchase-categories/${item['id']}', body: {'name': name});
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _delete(Map<String, dynamic> item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text('Delete "${item['name']}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final api = ApiClient();
      await api.delete('/purchase-categories/${item['id']}');
      if (mounted) _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.add),
              label: const Text('Add purchase category'),
            ),
          );
        }
        final item = _items[i - 1];
        return Card(
          child: ListTile(
            title: Text(item['name']?.toString() ?? ''),
            trailing: PopupMenuButton(
              itemBuilder: (c) => [
                const PopupMenuItem(value: 'edit', child: Text('Edit')),
                const PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
              onSelected: (v) {
                if (v == 'edit') _edit(item);
                if (v == 'delete') _delete(item);
              },
            ),
            onTap: () => _edit(item),
          ),
        );
      },
    );
  }
}

Future<String?> _showNameDialog(BuildContext context, {String initial = '', String? hint}) async {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Category name'),
      content: TextField(
        controller: c,
        decoration: InputDecoration(
          labelText: 'Name',
          hintText: hint,
        ),
        autofocus: true,
        onSubmitted: (_) => Navigator.pop(ctx, c.text.trim()),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
      ],
    ),
  );
}

class _NamePrice {
  _NamePrice(this.name, this.price);
  final String name;
  final double price;
}

Future<_NamePrice?> _showNamePriceDialog(BuildContext context, {required String name, required double price}) async {
  final nameC = TextEditingController(text: name);
  final priceC = TextEditingController(text: price > 0 ? price.toStringAsFixed(0) : '');
  return showDialog<_NamePrice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Service'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: nameC,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: priceC,
            decoration: const InputDecoration(labelText: 'Price (KES)'),
            keyboardType: TextInputType.number,
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final p = double.tryParse(priceC.text.trim()) ?? 0;
            Navigator.pop(ctx, _NamePrice(nameC.text.trim(), p));
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
