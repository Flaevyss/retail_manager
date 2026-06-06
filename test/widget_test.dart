// import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:retail_manager/main.dart';

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RetailManagerApp());

    expect(find.text('Retail Manager'), findsOneWidget);
  });
}
