import 'package:cambio_facil/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('converts USD to ARS', (tester) async {
    await tester.pumpWidget(const CambioFacilApp());

    await tester.enterText(find.byType(TextField), '2');
    await tester.tap(find.text('Convertir'));
    await tester.pump();

    expect(find.text('1750.00 ARS'), findsOneWidget);
  });
}

