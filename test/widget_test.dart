// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:eletro_dimensiona/main.dart';

void main() {
  testWidgets('tela inicial exibe marca e abre o dimensionador', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const EletroDimensionaApp());
    expect(find.byKey(const ValueKey('startup-splash')), findsOneWidget);
    expect(find.byKey(const ValueKey('startup-logo')), findsOneWidget);
    expect(find.text('App desenvolvido por Marcelo Veras'), findsOneWidget);
    expect(find.text('@marceloseletrica'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();
    expect(find.text('EletroDimensiona'), findsOneWidget);
    expect(find.text('DIMENSIONE COM CLAREZA'), findsOneWidget);
    expect(find.text('1. Configuração do projeto'), findsOneWidget);
  });
}
