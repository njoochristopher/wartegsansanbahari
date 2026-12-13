import 'package:flutter/material.dart';

import '../models/bahanbaku.dart';
import '../services/api_services.dart';
import 'tambah_edit_stok_screen.dart';

class StokBahanBakuScreen extends StatefulWidget {
  const StokBahanBakuScreen({super.key, this.token});

  final String? token;

  @override
  State<StokBahanBakuScreen> createState() => _StokBahanBakuScreenState();
}

class _StokBahanBakuScreenState extends State<StokBahanBakuScreen> {
  final _api = ApiService();
  List<BahanBakuModel> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await _api.getBahanBaku(token: widget.token);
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
        await _api.createBahanBaku(result, token: widget.token);
      } else {
        await _api.updateBahanBaku(result, token: widget.token);
      }
      await _loadItems();
      if (mounted) {
        _showMessage(item == null ? 'Bahan baku ditambahkan' : 'Stok diperbarui');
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
      await _api.deleteBahanBaku(item.id, token: widget.token);
      await _loadItems();
      if (mounted) _showMessage('Bahan baku dihapus');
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
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _loadItems,
        child: _loading && _items.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : _error != null && _items.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 100),
                      _ErrorState(message: _error!, onRetry: _loadItems),
                    ],
                  )
                : _items.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 100),
                          Icon(Icons.inventory_2_outlined, size: 56),
                          SizedBox(height: 12),
                          Center(child: Text('Belum ada data bahan baku')),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(12),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 4),
                        itemBuilder: (context, index) {
                          final item = _items[index];
                          final isOutOfStock = item.jumlah == 0;
                          final isLow = item.jumlah > 0 && item.jumlah <= 5;
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: isOutOfStock || isLow
                                    ? Theme.of(context).colorScheme.errorContainer
                                    : Theme.of(context).colorScheme.primaryContainer,
                                child: Icon(
                                  isOutOfStock || isLow
                                      ? Icons.warning_amber
                                      : Icons.inventory_2,
                                ),
                              ),
                              title: Text(item.nama),
                              subtitle: Text(
                                'Jumlah: ${item.jumlah} ${item.satuan}'
                                '${isOutOfStock ? ' - STOK HABIS' : isLow ? ' - stok menipis' : ''}',
                              ),
                              trailing: PopupMenuButton<String>(
                                onSelected: (action) {
                                  if (action == 'edit') _editItem(item);
                                  if (action == 'delete') _deleteItem(item);
                                },
                                itemBuilder: (_) => const [
                                  PopupMenuItem(
                                    value: 'edit',
                                    child: Text('Ubah'),
                                  ),
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: Text('Hapus'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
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