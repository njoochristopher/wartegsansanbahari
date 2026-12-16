import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wartegsansanbahari/models/bahanbaku.dart';
import 'package:wartegsansanbahari/models/transaksi.dart';
import 'package:wartegsansanbahari/services/api_services.dart';

void main() {
  test('membaca daftar stok API tanpa autentikasi', () async {
    final service = ApiService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/bahan-baku');
        expect(request.headers.containsKey('authorization'), isFalse);
        return http.Response(
          jsonEncode({
            'data': [
              {'id': 12, 'nama': 'Beras', 'jumlah': '0', 'satuan': 'kg'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final items = await service.getBahanBaku();

    expect(items, hasLength(1));
    expect(items.single.id, '12');
    expect(items.single.nama, 'Beras');
    expect(items.single.jumlah, 0);
  });

  test(
    'membaca menu dan mengirim pesanan dengan ID serta jumlah porsi',
    () async {
      final requests = <http.Request>[];
      final service = ApiService(
        client: MockClient((request) async {
          requests.add(request);
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode({
                'data': [
                  {
                    'id': 1,
                    'nama': 'Nasi',
                    'harga': 10000,
                    'porsi_tersedia': 5,
                    'bahan': [],
                  },
                ],
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({
              'data': {
                'id': 7,
                'nama_menu': 'Nasi',
                'jumlah': 2,
                'total_harga': 20000,
                'tanggal': '2026-12-16',
                'metode_pembayaran': 'cash',
                'sumber': 'pelanggan',
              },
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      );

      final menu = await service.getMenu();
      final order = await service.createPesanan(menuId: 1, jumlah: 2);

      expect(menu.single.nama, 'Nasi');
      expect(menu.single.harga, 10000);
      expect(menu.single.porsiTersedia, 5);
      expect(requests.map((request) => request.url.path), [
        '/menu',
        '/pesanan',
      ]);
      expect(requests.last.method, 'POST');
      expect(jsonDecode(requests.last.body), {'menu_id': 1, 'jumlah': 2});
      expect(order.totalHarga, 20000);
      expect(order.sumber, 'pelanggan');
    },
  );

  test('mengirim data stok saat membuat dan memperbarui bahan baku', () async {
    final requests = <http.Request>[];
    final service = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        return http.Response(
          jsonEncode({
            'data': {'id': '12', 'nama': 'Beras', 'jumlah': 5, 'satuan': 'kg'},
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    const item = BahanBakuModel(
      id: '12',
      nama: 'Beras',
      jumlah: 5,
      satuan: 'kg',
    );

    await service.createBahanBaku(item);
    await service.updateBahanBaku(item);

    expect(requests.map((request) => request.method), ['POST', 'PUT']);
    expect(requests.map((request) => request.url.path), [
      '/bahan-baku',
      '/bahan-baku/12',
    ]);
    expect(jsonDecode(requests.first.body), item.toJson());
    expect(
      requests.every(
        (request) => !request.headers.containsKey('authorization'),
      ),
      isTrue,
    );
  });

  test('menghapus bahan baku tanpa autentikasi', () async {
    late http.Request received;
    final service = ApiService(
      client: MockClient((request) async {
        received = request;
        return http.Response('', 204);
      }),
    );

    await service.deleteBahanBaku('12');

    expect(received.method, 'DELETE');
    expect(received.url.path, '/bahan-baku/12');
    expect(received.headers.containsKey('authorization'), isFalse);
  });

  test('membaca dan mengirim metode pembayaran transaksi', () async {
    final requests = <http.Request>[];
    final service = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 5,
                  'nama_menu': 'Nasi Ayam',
                  'jumlah': 1,
                  'total_harga': 18000,
                  'tanggal': '2026-12-15',
                  'metode_pembayaran': 'qris',
                  'qris_payload': '000201QRISTEST',
                  'status_pembayaran': 'pending',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          jsonEncode({'data': jsonDecode(request.body)}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final items = await service.getTransaksi();
    expect(items.single.metodePembayaran, 'qris');
    expect(items.single.qrisPayload, '000201QRISTEST');
    expect(items.single.statusPembayaran, 'pending');

    const cash = TransaksiModel(
      id: '',
      namaMenu: 'Es Teh',
      jumlah: 1,
      totalHarga: 5000,
      tanggal: '2026-12-15',
      metodePembayaran: 'cash',
    );
    await service.createTransaksi(cash);

    expect(requests.last.method, 'POST');
    expect(requests.last.url.path, '/transaksi');
    expect(jsonDecode(requests.last.body), cash.toJson());
    expect(jsonDecode(requests.last.body)['status_pembayaran'], 'lunas');
  });

  test('memperbarui dan menghapus transaksi melalui API', () async {
    final requests = <http.Request>[];
    final service = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'DELETE') {
          return http.Response('', 204);
        }
        return http.Response(
          jsonEncode({'data': jsonDecode(request.body)}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    const transaksi = TransaksiModel(
      id: '5',
      namaMenu: 'Nasi Ayam',
      jumlah: 2,
      totalHarga: 36000,
      tanggal: '2026-12-15',
      metodePembayaran: 'qris',
      qrisPayload: '000201QRISTEST',
    );

    await service.updateTransaksi(transaksi);
    await service.deleteTransaksi(transaksi.id);

    expect(requests.map((request) => request.method), ['PUT', 'DELETE']);
    expect(requests.map((request) => request.url.path), [
      '/transaksi/5',
      '/transaksi/5',
    ]);
    expect(jsonDecode(requests.first.body), transaksi.toJson());
    expect(
      requests.every(
        (request) => !request.headers.containsKey('authorization'),
      ),
      isTrue,
    );
  });

  test('mengonfirmasi pembayaran transaksi melalui API', () async {
    late http.Request received;
    final service = ApiService(
      client: MockClient((request) async {
        received = request;
        return http.Response(
          jsonEncode({
            'data': {
              'id': 8,
              'nama_menu': 'Nasi',
              'jumlah': 1,
              'total_harga': 10000,
              'tanggal': '2026-12-16',
              'metode_pembayaran': 'qris',
              'status_pembayaran': 'lunas',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    final transaction = await service.confirmTransaksiPayment('8');

    expect(received.method, 'POST');
    expect(received.url.path, '/transaksi/8/konfirmasi');
    expect(transaction.statusPembayaran, 'lunas');
  });
}
