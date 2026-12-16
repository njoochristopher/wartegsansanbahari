class BahanBakuModel {
  static const int batasStokMenipis = 5;

  const BahanBakuModel({
    required this.id,
    required this.nama,
    required this.jumlah,
    required this.satuan,
  });

  final String id;
  final String nama;
  final num jumlah;
  final String satuan;

  factory BahanBakuModel.fromJson(Map<String, dynamic> json) {
    return BahanBakuModel(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? json['name'] ?? '').toString(),
      jumlah:
          double.tryParse(
            (json['jumlah'] ?? json['quantity'] ?? 0).toString(),
          ) ??
          0,
      satuan: (json['satuan'] ?? json['unit'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'nama': nama,
    'jumlah': jumlah == jumlah.truncateToDouble() ? jumlah.toInt() : jumlah,
    'satuan': satuan,
  };

  String get jumlahTampilan {
    final value = jumlah.toDouble();
    return value == value.truncateToDouble()
        ? value.toInt().toString()
        : value
              .toStringAsFixed(6)
              .replaceFirst(RegExp(r'0+$'), '')
              .replaceFirst(RegExp(r'\.$'), '');
  }
}
