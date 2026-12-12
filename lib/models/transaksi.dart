class TransaksiModel {
  const TransaksiModel({
    required this.id,
    required this.namaMenu,
    required this.jumlah,
    required this.totalHarga,
    required this.tanggal,
  });

  final String id;
  final String namaMenu;
  final int jumlah;
  final double totalHarga;
  final String tanggal;

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    return TransaksiModel(
      id: (json['id'] ?? '').toString(),
      namaMenu: (json['nama_menu'] ?? json['namaMenu'] ?? json['menu'] ?? '').toString(),
      jumlah: int.tryParse((json['jumlah'] ?? json['quantity'] ?? 0).toString()) ?? 0,
      totalHarga: double.tryParse(
            (json['total_harga'] ?? json['totalHarga'] ?? 0).toString(),
          ) ??
          0,
      tanggal: (json['tanggal'] ?? json['date'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'nama_menu': namaMenu,
    'jumlah': jumlah,
    'total_harga': totalHarga,
    'tanggal': tanggal,
  };
}