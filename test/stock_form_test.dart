import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wartegsansanbahari/screens/tambah_edit_stok_screen.dart';

void main() {
  testWidgets('memilih bahan katalog dan menandai jumlah nol sebagai habis',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: TambahEditStokScreen()),
      ),
    );

    final dropdowns = find.byType(DropdownButtonFormField<String>);
    await tester.tap(dropdowns.first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lauk & protein').last);
    await tester.pumpAndSettle();

    await tester.tap(dropdowns.last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ayam').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '0');
    await tester.pump();

    expect(find.text('Stok habis'), findsOneWidget);
    expect(find.text('Ayam'), findsOneWidget);
  });
}
