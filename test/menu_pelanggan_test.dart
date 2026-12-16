import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wartegsansanbahari/screens/menu_pelanggan_screen.dart';
import 'package:wartegsansanbahari/services/api_services.dart';

void main() {
  testWidgets('menu habis tidak bisa dipesan dan pesanan mengirim jumlah', (
    tester,
  ) async {
    final requests = <http.Request>[];
    final api = ApiService(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'data': [
                {'id': 1, 'nama': 'Nasi', 'harga': 10000, 'porsi_tersedia': 2},
                {
                  'id': 2,
                  'nama': 'Menu habis',
                  'harga': 12000,
                  'porsi_tersedia': 0,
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
              'id': 1,
              'nama_menu': 'Nasi',
              'jumlah': 1,
              'total_harga': 10000,
              'tanggal': '2026-12-16',
            },
          }),
          201,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MenuPelangganScreen(api: api)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Tersedia 2 porsi'), findsOneWidget);
    expect(find.textContaining('Stok habis'), findsOneWidget);
    final soldOutOrderButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Habis'),
    );
    expect(soldOutOrderButton.onPressed, isNull);

    await tester.tap(find.widgetWithText(FilledButton, 'Pesan'));
    await tester.pumpAndSettle();

    final orderRequest = requests.firstWhere(
      (request) => request.url.path == '/pesanan',
    );
    expect(jsonDecode(orderRequest.body), {'menu_id': 1, 'jumlah': 1});
    expect(find.textContaining('berhasil dipesan'), findsOneWidget);
  });
}
