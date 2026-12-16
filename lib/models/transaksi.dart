class TransaksiModel {
  const TransaksiModel({
    required this.id,
    required this.namaMenu,
    required this.jumlah,
    required this.totalHarga,
    required this.tanggal,
    this.metodePembayaran = 'cash',
    this.qrisPayload,
    this.statusPembayaran = 'lunas',
    this.sumber = 'manual',
  });

  final String id;
  final String namaMenu;
  final int jumlah;
  final double totalHarga;
  final String tanggal;
  final String metodePembayaran;
  final String? qrisPayload;
  final String statusPembayaran;
  final String sumber;

  factory TransaksiModel.fromJson(Map<String, dynamic> json) {
    return TransaksiModel(
      id: (json['id'] ?? '').toString(),
      namaMenu: (json['nama_menu'] ?? json['namaMenu'] ?? json['menu'] ?? '')
          .toString(),
      jumlah:
          int.tryParse((json['jumlah'] ?? json['quantity'] ?? 0).toString()) ??
          0,
      totalHarga:
          double.tryParse(
            (json['total_harga'] ?? json['totalHarga'] ?? 0).toString(),
          ) ??
          0,
      tanggal: (json['tanggal'] ?? json['date'] ?? '').toString(),
      metodePembayaran:
          (json['metode_pembayaran'] ?? json['metodePembayaran'] ?? 'cash')
              .toString(),
      qrisPayload:
          json['qris_payload']?.toString() ?? json['qrisPayload']?.toString(),
      statusPembayaran:
          (json['status_pembayaran'] ?? json['statusPembayaran'] ?? 'lunas')
              .toString(),
      sumber: (json['sumber'] ?? 'manual').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
    if (id.isNotEmpty) 'id': id,
    'nama_menu': namaMenu,
    'jumlah': jumlah,
    'total_harga': totalHarga,
    'tanggal': tanggal,
    'metode_pembayaran': metodePembayaran,
    'status_pembayaran': statusPembayaran,
    if (qrisPayload != null && qrisPayload!.trim().isNotEmpty)
      'qris_payload': qrisPayload,
  };
}
