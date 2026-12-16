import 'package:flutter/material.dart';

import '../models/menu.dart';
import '../services/api_services.dart';

class MenuPelangganScreen extends StatefulWidget {
  const MenuPelangganScreen({super.key, this.api});

  final ApiService? api;

  @override
  State<MenuPelangganScreen> createState() => _MenuPelangganScreenState();
}

class _MenuPelangganScreenState extends State<MenuPelangganScreen> {
  late final ApiService _api;
  List<MenuModel> _menus = [];
  final Map<int, int> _quantities = {};
  bool _loading = true;
  String? _error;
  int? _orderingMenuId;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? ApiService();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final menus = await _api.getMenu();
      if (!mounted) return;
      setState(() {
        _menus = menus;
        for (final menu in menus) {
          final selected = _quantities[menu.id] ?? 1;
          _quantities[menu.id] = menu.porsiTersedia == 0
              ? 1
              : selected.clamp(1, menu.porsiTersedia).toInt();
        }
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _order(MenuModel menu) async {
    final quantity = _quantities[menu.id] ?? 1;
    setState(() => _orderingMenuId = menu.id);
    try {
      final order = await _api.createPesanan(menuId: menu.id, jumlah: quantity);
      await _loadMenu();
      if (mounted) {
        _showMessage(
          '${order.namaMenu} $quantity porsi berhasil dipesan '
          '(Rp ${order.totalHarga.toStringAsFixed(0)})',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
      await _loadMenu();
    } finally {
      if (mounted) setState(() => _orderingMenuId = null);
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
    return RefreshIndicator(
      onRefresh: _loadMenu,
      child: _loading && _menus.isEmpty
          ? ListView(
              children: const [
                SizedBox(height: 180),
                Center(child: CircularProgressIndicator()),
              ],
            )
          : _error != null && _menus.isEmpty
          ? ListView(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 100),
                const Icon(Icons.cloud_off_outlined, size: 48),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                TextButton(
                  onPressed: _loadMenu,
                  child: const Text('Coba lagi'),
                ),
              ],
            )
          : ListView(
              padding: const EdgeInsets.all(12),
              children: [
                const Card(
                  child: ListTile(
                    leading: Icon(Icons.restaurant_menu),
                    title: Text('Menu pelanggan'),
                    subtitle: Text(
                      'Jumlah porsi tersedia dihitung dari stok bahan baku.',
                    ),
                  ),
                ),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null)
                  ListTile(
                    leading: const Icon(Icons.error_outline),
                    title: Text(_error!),
                  ),
                if (_menus.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: Text('Belum ada menu')),
                  ),
                ..._menus.map(_menuCard),
              ],
            ),
    );
  }

  Widget _menuCard(MenuModel menu) {
    final available = menu.porsiTersedia;
    final quantity = _quantities[menu.id] ?? 1;
    final unavailable = available <= 0;
    final ordering = _orderingMenuId == menu.id;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.rice_bowl)),
              title: Text(menu.nama),
              subtitle: Text(
                'Rp ${menu.harga.toStringAsFixed(0)}'
                '  •  ${unavailable ? 'Stok habis' : 'Tersedia $available porsi'}',
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                IconButton(
                  tooltip: 'Kurangi jumlah',
                  onPressed: quantity <= 1
                      ? null
                      : () =>
                            setState(() => _quantities[menu.id] = quantity - 1),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text('$quantity porsi'),
                IconButton(
                  tooltip: 'Tambah jumlah',
                  onPressed: unavailable || quantity >= available
                      ? null
                      : () =>
                            setState(() => _quantities[menu.id] = quantity + 1),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: unavailable || ordering
                      ? null
                      : () => _order(menu),
                  child: ordering
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(unavailable ? 'Habis' : 'Pesan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _errorText(Object error) =>
    error.toString().replaceFirst('Exception: ', '');
