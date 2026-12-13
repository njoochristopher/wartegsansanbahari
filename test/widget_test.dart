import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wartegsansanbahari/main.dart';

void main() {
  testWidgets('menampilkan formulir login aplikasi', (tester) async {
    await tester.pumpWidget(const KantinApp());

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('passwordField')), findsOneWidget);
    expect(find.byKey(const Key('loginButton')), findsOneWidget);
  });
}
