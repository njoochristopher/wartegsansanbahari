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
  final int jumlah;
  final String satuan;

  factory BahanBakuModel.fromJson(Map<String, dynamic> json) {
    return BahanBakuModel(
      id: (json['id'] ?? '').toString(),
      nama: (json['nama'] ?? json['name'] ?? '').toString(),
      jumlah:
          int.tryParse((json['jumlah'] ?? json['quantity'] ?? 0).toString()) ??
          0,
      satuan: (json['satuan'] ?? json['unit'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'nama': nama,
    'jumlah': jumlah,
    'satuan': satuan,
  };
}
