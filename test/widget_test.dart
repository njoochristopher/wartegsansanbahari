import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wartegsansanbahari/main.dart';

void main() {
  testWidgets('membuka dashboard tanpa meminta login', (tester) async {
    await tester.pumpWidget(const KantinApp());

    expect(find.text('Ringkasan Operasional'), findsOneWidget);
    expect(find.text('Ringkasan'), findsOneWidget);
    expect(find.text('Masuk'), findsNothing);
    expect(find.byIcon(Icons.logout), findsNothing);
  });
}
