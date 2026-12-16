import 'package:flutter/material.dart';

import '../models/bahanbaku.dart';
import '../models/transaksi.dart';
import '../services/api_services.dart';
import 'menu_pelanggan_screen.dart';
import 'stok_bahan_baku_screen.dart';
import 'transaksi_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      const _DashboardOverview(),
      const StokBahanBakuScreen(),
      const MenuPelangganScreen(),
      const TransaksiScreen(),
    ];
    const titles = [
      'Ringkasan Operasional',
      'Stok Bahan Baku',
      'Menu Pelanggan',
      'Transaksi',
    ];

    return Scaffold(
      appBar: AppBar(title: Text(titles[_selectedIndex])),
      body: IndexedStack(index: _selectedIndex, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Ringkasan',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Stok',
          ),
          NavigationDestination(
            icon: Icon(Icons.restaurant_menu_outlined),
            selectedIcon: Icon(Icons.restaurant_menu),
            label: 'Menu',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
        ],
      ),
    );
  }
}

class _DashboardOverview extends StatefulWidget {
  const _DashboardOverview();

  @override
  State<_DashboardOverview> createState() => _DashboardOverviewState();
}

class _DashboardOverviewState extends State<_DashboardOverview> {
  final _api = ApiService();
  List<BahanBakuModel> _stok = [];
  List<TransaksiModel> _transaksi = [];
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await Future.wait([
        _api.getBahanBaku(),
        _api.getTransaksi(),
      ]);
      if (!mounted) return;
      setState(() {
        _stok = result[0] as List<BahanBakuModel>;
        _transaksi = result[1] as List<TransaksiModel>;
      });
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowStock = _stok
        .where((item) => item.jumlah <= BahanBakuModel.batasStokMenipis)
        .length;
    final paidTransactions = _transaksi
        .where((transaksi) => transaksi.statusPembayaran == 'lunas')
        .toList(growable: false);
    final pendingTransactions = _transaksi
        .where((transaksi) => transaksi.statusPembayaran == 'pending')
        .length;
    final omzet = paidTransactions.fold<double>(
      0,
      (total, transaksi) => total + transaksi.totalHarga,
    );

    return RefreshIndicator(
      onRefresh: _loadSummary,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.storefront)),
              title: const Text('Warteg Sansan Bahari'),
              subtitle: const Text('Ringkasan kondisi operasional'),
              trailing: IconButton(
                tooltip: 'Muat ulang',
                onPressed: _loadSummary,
                icon: const Icon(Icons.refresh),
              ),
            ),
          ),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Card(
              color: Theme.of(context).colorScheme.errorContainer,
              child: ListTile(
                leading: const Icon(Icons.error_outline),
                title: const Text('Ringkasan belum tersedia'),
                subtitle: Text(_error!),
                trailing: IconButton(
                  tooltip: 'Coba lagi',
                  onPressed: _loadSummary,
                  icon: const Icon(Icons.refresh),
                ),
              ),
            ),
          const SizedBox(height: 8),
          _SummaryCard(
            icon: Icons.inventory_2_outlined,
            label: 'Jenis bahan baku',
            value: _loading ? '...' : '${_stok.length}',
          ),
          _SummaryCard(
            icon: Icons.warning_amber_outlined,
            label: 'Stok perlu diperiksa',
            value: _loading ? '...' : '$lowStock',
          ),
          _SummaryCard(
            icon: Icons.receipt_long_outlined,
            label: 'Total transaksi tercatat',
            value: _loading ? '...' : '${_transaksi.length}',
          ),
          _SummaryCard(
            icon: Icons.hourglass_top_outlined,
            label: 'Menunggu konfirmasi',
            value: _loading ? '...' : '$pendingTransactions',
          ),
          _SummaryCard(
            icon: Icons.payments_outlined,
            label: 'Omzet transaksi lunas',
            value: _loading ? '...' : 'Rp ${omzet.toStringAsFixed(0)}',
          ),
          const SizedBox(height: 12),
          const Text(
            'Ringkasan diperbarui dari REST API. Gunakan tab Stok atau Transaksi untuk mengelola data.',
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
        title: Text(label),
        trailing: Text(value, style: Theme.of(context).textTheme.titleLarge),
      ),
    );
  }
}

String _errorText(Object error) =>
    error.toString().replaceFirst('Exception: ', '');
