import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:wartegsansanbahari/screens/stok_bahan_baku_screen.dart';
import 'package:wartegsansanbahari/services/api_services.dart';

void main() {
  testWidgets('mencatat belanja sebagai penambahan stok melalui REST API', (
    tester,
  ) async {
    var currentStock = 2;
    Map<String, dynamic>? updatedItem;
    final service = ApiService(
      client: MockClient((request) async {
        if (request.method == 'GET') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  'id': 12,
                  'nama': 'Beras',
                  'jumlah': currentStock,
                  'satuan': 'kg',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }

        expect(request.method, 'PUT');
        updatedItem = jsonDecode(request.body) as Map<String, dynamic>;
        currentStock = updatedItem!['jumlah'] as int;
        return http.Response(
          jsonEncode({'data': updatedItem}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: StokBahanBakuScreen(api: service)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Perlu dibeli (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat belanja / tambah stok'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '0');
    await tester.tap(find.text('Tambah ke stok'));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan jumlah lebih dari 0'), findsOneWidget);
    expect(updatedItem, isNull);

    await tester.enterText(find.byType(TextFormField), '3');
    await tester.tap(find.text('Tambah ke stok'));
    await tester.pumpAndSettle();

    expect(updatedItem, containsPair('jumlah', 5));
    expect(find.text('Jumlah: 5 kg - stok menipis'), findsOneWidget);
  });
}
