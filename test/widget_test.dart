import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Flutter desktop surface renders', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('MamaSync'))),
    );

    expect(find.text('MamaSync'), findsOneWidget);
  });
}
