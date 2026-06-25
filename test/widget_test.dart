import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bounce_fury/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const BounceFuryApp());
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
