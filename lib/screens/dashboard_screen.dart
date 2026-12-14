import 'package:flutter/material.dart';

import '../models/bahanbaku.dart';
import '../models/transaksi.dart';
import '../services/api_services.dart';
import 'login_screen.dart';
import 'stok_bahan_baku_screen.dart';
import 'transaksi_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.token, this.userName});

  final String? token;
  final String? userName;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text('Anda perlu login kembali untuk mengakses data.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardOverview(token: widget.token, userName: widget.userName),
      StokBahanBakuScreen(token: widget.token),
      TransaksiScreen(token: widget.token),
    ];
    const titles = ['Ringkasan Operasional', 'Stok Bahan Baku', 'Transaksi'];

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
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
  const _DashboardOverview({required this.token, required this.userName});

  final String? token;
  final String? userName;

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
        _api.getBahanBaku(token: widget.token),
        _api.getTransaksi(token: widget.token),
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
    final omzet = _transaksi.fold<double>(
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
              subtitle: Text(
                widget.userName == null
                    ? 'Ringkasan kondisi operasional'
                    : 'Halo, ${widget.userName}',
              ),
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
            icon: Icons.payments_outlined,
            label: 'Omzet dari data transaksi',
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
