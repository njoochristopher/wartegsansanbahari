import 'package:flutter/material.dart';

import '../models/bahanbaku.dart';

class TambahEditStokScreen extends StatefulWidget {
  const TambahEditStokScreen({super.key, this.item});

  final BahanBakuModel? item;

  @override
  State<TambahEditStokScreen> createState() => _TambahEditStokScreenState();
}

class _TambahEditStokScreenState extends State<TambahEditStokScreen> {
  static const Map<String, Map<String, String>> _catalog = {
    'Sayuran': {
      'Bayam': 'ikat',
      'Kangkung': 'ikat',
      'Kol': 'kg',
      'Sawi': 'ikat',
      'Wortel': 'kg',
      'Tomat': 'kg',
    },
    'Lauk & protein': {
      'Telur': 'butir',
      'Ayam': 'kg',
      'Ikan': 'kg',
      'Tempe': 'papan',
      'Tahu': 'pcs',
      'Perkedel': 'pcs',
    },
    'Minuman': {
      'Kopi': 'sachet',
      'Nutrisari': 'sachet',
      'Teh': 'sachet',
      'Air mineral': 'botol',
    },
    'Sembako': {
      'Beras': 'kg',
      'Minyak goreng': 'liter',
      'Gula pasir': 'kg',
      'Tepung terigu': 'kg',
    },
    'Bumbu': {
      'Bawang merah': 'kg',
      'Bawang putih': 'kg',
      'Cabai': 'kg',
      'Garam': 'pak',
      'Merica': 'pak',
      'Kecap': 'botol',
      'Kaldu bubuk': 'sachet',
    },
    'Lainnya': {},
  };

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nama;
  late final TextEditingController _jumlah;
  late final TextEditingController _satuan;
  late String _category;
  String? _selectedBahan;

  @override
  void initState() {
    super.initState();
    final existing = widget.item;
    _nama = TextEditingController(text: existing?.nama ?? '');
    _jumlah = TextEditingController(
      text: existing == null ? '' : existing.jumlahTampilan,
    );
    _satuan = TextEditingController(text: existing?.satuan ?? '');
    _category = _categoryFor(existing?.nama);
    final options = _catalog[_category]!;
    _selectedBahan = options.containsKey(existing?.nama)
        ? existing?.nama
        : null;
  }

  @override
  void dispose() {
    _nama.dispose();
    _jumlah.dispose();
    _satuan.dispose();
    super.dispose();
  }

  String _categoryFor(String? name) {
    for (final entry in _catalog.entries) {
      if (entry.value.containsKey(name)) return entry.key;
    }
    return 'Lainnya';
  }

  void _changeCategory(String? category) {
    if (category == null) return;
    setState(() {
      _category = category;
      final options = _catalog[category]!;
      _selectedBahan = options.isEmpty ? null : options.keys.first;
      _nama.text = _selectedBahan ?? '';
      if (_selectedBahan != null) {
        _satuan.text = options[_selectedBahan]!;
      }
    });
  }

  void _changeBahan(String? name) {
    if (name == null) return;
    setState(() {
      _selectedBahan = name;
      _nama.text = name;
      _satuan.text = _catalog[_category]![name]!;
    });
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final name = _category == 'Lainnya' ? _nama.text.trim() : _selectedBahan!;
    Navigator.pop(
      context,
      BahanBakuModel(
        id: widget.item?.id ?? '',
        nama: name,
        jumlah: double.parse(_jumlah.text),
        satuan: _satuan.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stockCount = double.tryParse(_jumlah.text);
    final stockStatus = stockCount == 0
        ? 'Stok habis'
        : stockCount != null && stockCount <= BahanBakuModel.batasStokMenipis
        ? 'Stok menipis'
        : 'Stok tersedia';
    final statusColor =
        stockCount != null && stockCount <= BahanBakuModel.batasStokMenipis
        ? Theme.of(context).colorScheme.error
        : Theme.of(context).colorScheme.primary;
    final options = _catalog[_category]!;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.item == null ? 'Tambah bahan baku' : 'Ubah stok',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Kategori bahan'),
                items: _catalog.keys
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: _changeCategory,
              ),
              const SizedBox(height: 12),
              if (_category == 'Lainnya')
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(labelText: 'Nama bahan'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Nama bahan wajib diisi'
                      : null,
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedBahan,
                  decoration: const InputDecoration(labelText: 'Pilih bahan'),
                  items: options.keys
                      .map(
                        (name) =>
                            DropdownMenuItem(value: name, child: Text(name)),
                      )
                      .toList(),
                  onChanged: _changeBahan,
                  validator: (value) =>
                      value == null ? 'Pilih bahan terlebih dahulu' : null,
                ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _jumlah,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Jumlah stok',
                  helperText: 'Isi 0 jika bahan sedang habis',
                ),
                onChanged: (_) => setState(() {}),
                validator: (value) {
                  final amount = double.tryParse(value ?? '');
                  if (amount == null || amount < 0) {
                    return 'Masukkan jumlah yang valid';
                  }
                  return null;
                },
              ),
              if (stockCount != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      stockCount <= BahanBakuModel.batasStokMenipis
                          ? Icons.warning_amber_outlined
                          : Icons.check_circle_outline,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      stockStatus,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _satuan,
                decoration: const InputDecoration(
                  labelText: 'Satuan (kg, liter, pcs, ...)',
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Satuan wajib diisi'
                    : null,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                child: const Text('Simpan stok'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
