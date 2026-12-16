import 'package:flutter/material.dart';

import '../models/bahanbaku.dart';
import '../services/api_services.dart';
import 'tambah_edit_stok_screen.dart';

class StokBahanBakuScreen extends StatefulWidget {
  const StokBahanBakuScreen({super.key, this.api});

  final ApiService? api;

  @override
  State<StokBahanBakuScreen> createState() => _StokBahanBakuScreenState();
}

class _StokBahanBakuScreenState extends State<StokBahanBakuScreen> {
  late final ApiService _api;
  List<BahanBakuModel> _items = [];
  bool _loading = true;
  String? _error;
  bool _showNeedsRestock = false;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.getBahanBaku();
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editItem([BahanBakuModel? item]) async {
    final result = await showModalBottomSheet<BahanBakuModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => TambahEditStokScreen(item: item),
    );
    if (result == null || !mounted) return;

    try {
      if (item == null) {
        await _api.createBahanBaku(result);
      } else {
        await _api.updateBahanBaku(result);
      }
      await _loadItems();
      if (mounted) {
        _showMessage(
          item == null ? 'Bahan baku ditambahkan' : 'Stok diperbarui',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  Future<void> _deleteItem(BahanBakuModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus bahan baku?'),
        content: Text('Data "${item.nama}" akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deleteBahanBaku(item.id);
      await _loadItems();
      if (mounted) _showMessage('Bahan baku dihapus');
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  Future<void> _restockItem(BahanBakuModel item) async {
    final amount = await showDialog<double>(
      context: context,
      builder: (_) => const _RestockDialog(),
    );
    if (amount == null || !mounted) return;

    try {
      await _api.updateBahanBaku(
        BahanBakuModel(
          id: item.id,
          nama: item.nama,
          jumlah: item.jumlah + amount,
          satuan: item.satuan,
        ),
      );
      await _loadItems();
      if (mounted) {
        _showMessage(
          '${item.nama} bertambah ${_formatQuantity(amount)} ${item.satuan}',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final needsRestock = _items
        .where((item) => item.jumlah <= BahanBakuModel.batasStokMenipis)
        .toList(growable: false);
    final visibleItems = _showNeedsRestock ? needsRestock : _items;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadItems,
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            Card(
              child: ListTile(
                leading: const Icon(Icons.shopping_cart_outlined),
                title: Text('${needsRestock.length} stok perlu diperiksa'),
                subtitle: const Text(
                  'Bahan makanan dan minuman yang habis atau menipis',
                ),
                trailing: IconButton(
                  tooltip: 'Muat ulang stok',
                  onPressed: _loadItems,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: Text('Semua (${_items.length})'),
                  selected: !_showNeedsRestock,
                  onSelected: (_) => setState(() => _showNeedsRestock = false),
                ),
                ChoiceChip(
                  label: Text('Perlu dibeli (${needsRestock.length})'),
                  selected: _showNeedsRestock,
                  onSelected: (_) => setState(() => _showNeedsRestock = true),
                ),
              ],
            ),
            if (_loading && _items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_error != null && _items.isEmpty)
              _ErrorState(message: _error!, onRetry: _loadItems)
            else if (_items.isEmpty)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: Text('Belum ada data bahan baku')),
              )
            else if (visibleItems.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Tidak ada stok yang perlu dibeli')),
              )
            else
              ...visibleItems.map((item) {
                final isOutOfStock = item.jumlah == 0;
                final isLow = item.jumlah <= BahanBakuModel.batasStokMenipis;
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isLow
                          ? Theme.of(context).colorScheme.errorContainer
                          : Theme.of(context).colorScheme.primaryContainer,
                      child: Icon(
                        isLow ? Icons.warning_amber : Icons.inventory_2,
                      ),
                    ),
                    title: Text(item.nama),
                    subtitle: Text(
                      'Jumlah: ${item.jumlahTampilan} ${item.satuan}'
                      '${isOutOfStock
                          ? ' - STOK HABIS'
                          : isLow
                          ? ' - stok menipis'
                          : ''}',
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        if (action == 'restock') _restockItem(item);
                        if (action == 'edit') _editItem(item);
                        if (action == 'delete') _deleteItem(item);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'restock',
                          child: Text('Catat belanja / tambah stok'),
                        ),
                        PopupMenuItem(value: 'edit', child: Text('Ubah')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus')),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _editItem(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah bahan'),
      ),
    );
  }
}

class _RestockDialog extends StatefulWidget {
  const _RestockDialog();

  @override
  State<_RestockDialog> createState() => _RestockDialogState();
}

class _RestockDialogState extends State<_RestockDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amount = TextEditingController();

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Catat belanja bahan'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Jumlah yang dibeli',
            helperText: 'Jumlah ini akan ditambahkan ke stok saat ini',
          ),
          validator: (value) {
            final amount = double.tryParse(value ?? '');
            if (amount == null || amount <= 0) {
              return 'Masukkan jumlah lebih dari 0';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState?.validate() ?? false) {
              Navigator.pop(context, double.parse(_amount.text));
            }
          },
          child: const Text('Tambah ke stok'),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

String _errorText(Object error) =>
    error.toString().replaceFirst('Exception: ', '');

String _formatQuantity(double value) => value == value.truncateToDouble()
    ? value.toInt().toString()
    : value
          .toStringAsFixed(6)
          .replaceFirst(RegExp(r'0+$'), '')
          .replaceFirst(RegExp(r'\.$'), '');
