import 'package:cambio_facil/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('validates invalid amounts', (tester) async {
    await tester.pumpWidget(const CambioFacilApp());

    await tester.enterText(find.byType(TextField), 'abc');
    await tester.tap(find.text('Convertir'));
    await tester.pump();

    expect(find.text('Ingresa una cantidad valida'), findsOneWidget);
  });
}
