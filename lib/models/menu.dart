class MenuModel {
  const MenuModel({
    required this.id,
    required this.nama,
    required this.harga,
    required this.porsiTersedia,
  });

  final int id;
  final String nama;
  final double harga;
  final int porsiTersedia;

  factory MenuModel.fromJson(Map<String, dynamic> json) => MenuModel(
    id: int.parse((json['id'] ?? 0).toString()),
    nama: (json['nama'] ?? json['nama_menu'] ?? '').toString(),
    harga: double.parse((json['harga'] ?? 0).toString()),
    porsiTersedia: int.parse((json['porsi_tersedia'] ?? 0).toString()),
  );
}
