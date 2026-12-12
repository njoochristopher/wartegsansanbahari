// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:wartegsansanbahari/main.dart';

void main() {
  testWidgets('Menampilkan Login di Form', (WidgetTester tester) async {
    await tester.pumpWidget(const WartegSansanBahariApp());

    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byKey(const Key('emailField')), findsOneWidget);
    expect(find.byKey(const Key('emailPassword')), findsOneWidget);
    expect(find.byKey(const Key('emailLogin')), findsOneWidget);
  }); // testWidgets('Menampilkan Login di Form')
}
