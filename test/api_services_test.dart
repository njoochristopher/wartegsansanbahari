import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wartegsansanbahari/models/bahanbaku.dart';
import 'package:wartegsansanbahari/models/login.dart';
import 'package:wartegsansanbahari/services/api_services.dart';

void main() {
  test('menolak login gagal walau server membalas HTTP 200', () async {
    final service = ApiService(
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({'success': false, 'message': 'Kredensial tidak valid'}),
          200,
          headers: {'content-type': 'application/json'},
        ),
      ),
    );

    await expectLater(
      service.login(
        const UserModel(email: 'user@example.com', password: 'wrong-password'),
      ),
      throwsA(
        isA<Exception>().having(
          (error) => error.toString(),
          'message',
          contains('Kredensial tidak valid'),
        ),
      ),
    );
  });

  test('mengirim bearer token dan membaca daftar stok API', () async {
    final service = ApiService(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/bahan-baku');
        expect(request.headers['authorization'], 'Bearer access-token');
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

    final items = await service.getBahanBaku(token: 'access-token');

    expect(items, hasLength(1));
    expect(items.single.id, '12');
    expect(items.single.nama, 'Beras');
    expect(items.single.jumlah, 0);
  });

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

    await service.createBahanBaku(item, token: 'access-token');
    await service.updateBahanBaku(item, token: 'access-token');

    expect(requests.map((request) => request.method), ['POST', 'PUT']);
    expect(requests.map((request) => request.url.path), [
      '/bahan-baku',
      '/bahan-baku/12',
    ]);
    expect(jsonDecode(requests.first.body), item.toJson());
    expect(requests.first.headers['authorization'], 'Bearer access-token');
  });

  test('menghapus bahan baku dengan endpoint dan token yang benar', () async {
    late http.Request received;
    final service = ApiService(
      client: MockClient((request) async {
        received = request;
        return http.Response('', 204);
      }),
    );

    await service.deleteBahanBaku('12', token: 'access-token');

    expect(received.method, 'DELETE');
    expect(received.url.path, '/bahan-baku/12');
    expect(received.headers['authorization'], 'Bearer access-token');
  });
}
