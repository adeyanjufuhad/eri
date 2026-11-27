import 'package:eri/theme/logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('wordmark keeps the 112:48 shape and reads as "Eri"', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [EriWordmark(height: 24), EriMark(size: 30)]),
        ),
      ),
    );
    expect(tester.getSize(find.byType(EriWordmark)), const Size(56, 24));
    expect(tester.getSize(find.byType(EriMark)), const Size(30, 30));
    expect(find.bySemanticsLabel('Eri'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
