import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
}
