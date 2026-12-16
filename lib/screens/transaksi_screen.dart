import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/transaksi.dart';
import '../services/api_services.dart';

class TransaksiScreen extends StatefulWidget {
  const TransaksiScreen({super.key});

  @override
  State<TransaksiScreen> createState() => _TransaksiScreenState();
}

class _TransaksiScreenState extends State<TransaksiScreen> {
  final _api = ApiService();
  List<TransaksiModel> _items = [];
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
      final items = await _api.getTransaksi();
      if (mounted) setState(() => _items = items);
    } catch (error) {
      if (mounted) setState(() => _error = _errorText(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editItem([TransaksiModel? item]) async {
    final result = await showModalBottomSheet<TransaksiModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _TransaksiForm(item: item),
    );
    if (result == null || !mounted) return;

    try {
      if (item == null) {
        await _api.createTransaksi(result);
      } else {
        await _api.updateTransaksi(result);
      }
      await _loadItems();
      if (mounted) {
        _showMessage(
          item == null ? 'Transaksi ditambahkan' : 'Transaksi diperbarui',
        );
      }
    } catch (error) {
      if (mounted) _showMessage(_errorText(error), isError: true);
    }
  }

  Future<void> _deleteItem(TransaksiModel item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text('Transaksi "${item.namaMenu}" akan dihapus.'),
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
      await _api.deleteTransaksi(item.id);
      await _loadItems();
      if (mounted) _showMessage('Transaksi dihapus');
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
                  Icon(Icons.receipt_long_outlined, size: 56),
                  SizedBox(height: 12),
                  Center(child: Text('Belum ada transaksi')),
                ],
              )
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 4),
                itemBuilder: (context, index) {
                  final item = _items[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.receipt_long),
                      ),
                      title: Text(item.namaMenu),
                      subtitle: Text(
                        '${item.tanggal}  |  ${item.jumlah} porsi'
                        '  |  Rp ${item.totalHarga.toStringAsFixed(0)}'
                        '  |  ${item.metodePembayaran == 'qris' ? 'QRIS' : 'Cash'}'
                        '  |  ${item.statusPembayaran == 'lunas' ? 'Lunas' : 'Menunggu konfirmasi'}',
                      ),
                      trailing: item.sumber == 'pelanggan'
                          ? const Chip(label: Text('Pelanggan'))
                          : PopupMenuButton<String>(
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
        label: const Text('Tambah transaksi'),
      ),
    );
  }
}

class _TransaksiForm extends StatefulWidget {
  const _TransaksiForm({this.item});

  final TransaksiModel? item;

  @override
  State<_TransaksiForm> createState() => _TransaksiFormState();
}

class _TransaksiFormState extends State<_TransaksiForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaMenu;
  late final TextEditingController _jumlah;
  late final TextEditingController _totalHarga;
  late final TextEditingController _tanggal;
  late final TextEditingController _qrisPayload;
  String _metodePembayaran = 'cash';
  String _statusPembayaran = 'lunas';

  @override
  void initState() {
    super.initState();
    _namaMenu = TextEditingController(text: widget.item?.namaMenu ?? '');
    _jumlah = TextEditingController(
      text: widget.item == null ? '' : '${widget.item!.jumlah}',
    );
    _totalHarga = TextEditingController(
      text: widget.item == null ? '' : '${widget.item!.totalHarga}',
    );
    _tanggal = TextEditingController(
      text: widget.item?.tanggal ?? _todayAsIsoDate(),
    );
    _qrisPayload = TextEditingController(text: widget.item?.qrisPayload ?? '');
    _metodePembayaran = widget.item?.metodePembayaran == 'qris'
        ? 'qris'
        : 'cash';
    _statusPembayaran = widget.item?.statusPembayaran ?? 'lunas';
  }

  @override
  void dispose() {
    _namaMenu.dispose();
    _jumlah.dispose();
    _totalHarga.dispose();
    _tanggal.dispose();
    _qrisPayload.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final current = DateTime.tryParse(_tanggal.text) ?? DateTime.now();
    final selected = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (selected == null) return;
    _tanggal.text = _isoDate(selected);
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final transaksi = TransaksiModel(
      id: widget.item?.id ?? '',
      namaMenu: _namaMenu.text.trim(),
      jumlah: int.parse(_jumlah.text),
      totalHarga: double.parse(_totalHarga.text),
      tanggal: _tanggal.text,
      metodePembayaran: _metodePembayaran,
      statusPembayaran: _statusPembayaran,
      qrisPayload: _metodePembayaran == 'qris'
          ? _qrisPayload.text.trim()
          : null,
    );

    if (_metodePembayaran == 'qris' && _statusPembayaran == 'lunas') {
      final paid = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pembayaran QRIS'),
          content: SizedBox(
            width: 280,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QrImageView(
                  data: _qrisPayload.text.trim(),
                  version: QrVersions.auto,
                  size: 220,
                ),
                const SizedBox(height: 12),
                Text(
                  'Rp ${transaksi.totalHarga.toStringAsFixed(0)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Pindai QRIS, lalu konfirmasi setelah pembayaran diterima.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Pembayaran diterima'),
            ),
          ],
        ),
      );
      if (paid != true || !mounted) return;
    }

    Navigator.pop(context, transaksi);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.item == null ? 'Tambah transaksi' : 'Ubah transaksi',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _namaMenu,
              decoration: const InputDecoration(
                labelText: 'Nama menu',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama menu wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _jumlah,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Jumlah porsi',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final amount = int.tryParse(value ?? '');
                if (amount == null || amount <= 0) {
                  return 'Jumlah harus lebih dari 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _totalHarga,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Total harga (Rp)',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final amount = double.tryParse(value ?? '');
                if (amount == null || amount < 0) {
                  return 'Masukkan total harga yang valid';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _tanggal,
              readOnly: true,
              onTap: _pickDate,
              decoration: const InputDecoration(
                labelText: 'Tanggal',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              validator: (value) => DateTime.tryParse(value ?? '') == null
                  ? 'Pilih tanggal yang valid'
                  : null,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: _metodePembayaran,
              decoration: const InputDecoration(
                labelText: 'Metode pembayaran',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: 'cash', child: Text('Cash / Tunai')),
                DropdownMenuItem(value: 'qris', child: Text('QRIS')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _metodePembayaran = value);
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _statusPembayaran,
              decoration: const InputDecoration(
                labelText: 'Status pembayaran',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(
                  value: 'pending',
                  child: Text('Menunggu konfirmasi'),
                ),
                DropdownMenuItem(value: 'lunas', child: Text('Lunas')),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _statusPembayaran = value);
              },
            ),
            if (_metodePembayaran == 'qris') ...[
              const SizedBox(height: 12),
              TextFormField(
                controller: _qrisPayload,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Kode QRIS merchant',
                  hintText: 'Tempel payload QRIS yang diterbitkan merchant',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Kode QRIS wajib diisi'
                    : null,
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(onPressed: _submit, child: const Text('Simpan')),
          ],
        ),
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

String _todayAsIsoDate() => _isoDate(DateTime.now());

String _isoDate(DateTime value) =>
    '${value.year.toString().padLeft(4, '0')}-'
    '${value.month.toString().padLeft(2, '0')}-'
    '${value.day.toString().padLeft(2, '0')}';

String _errorText(Object error) =>
    error.toString().replaceFirst('Exception: ', '');
