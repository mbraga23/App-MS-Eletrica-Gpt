import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/main.dart';

const outlet = LoadItem(
  type: LoadType.outlet,
  name: 'Tomadas',
  quantity: 1,
  power: 1800,
  voltage: 127,
  length: 0,
  powerFactor: 1,
);

void main() {
  test('percentage fields are explicit and reject malformed values', () {
    expect(parseElectricalPercentage('1'), .01);
    expect(parseElectricalPercentage('95,5'), .955);
    expect(parseElectricalPercentage('100'), 1);
    for (final value in ['0', '-1', '101', 'NaN', 'Infinity', 'abc', '']) {
      expect(parseElectricalPercentage(value), isNull);
    }
    expect(parseFiniteElectricalNumber('Infinity'), isNull);
    expect(parseFiniteElectricalNumber('NaN'), isNull);
  });

  test('all approved combinations preserve thermal coordination', () {
    for (final current in [0.1, 10.0, 14.2, 16.0, 16.01, 25.0, 120.0, 300.0]) {
      for (final grouping in [1.0, .8, .7, .65]) {
        for (final temperature in [.71, 1.0, 1.12]) {
          final result = selectProtectionFor(
            outlet,
            current,
            grouping,
            temperatureFactor: temperature,
          );
          if (result.valid) {
            expect(result.breaker, greaterThanOrEqualTo(current));
            expect(
              result.breaker,
              lessThanOrEqualTo(
                result.conductor.capacity * grouping * temperature,
              ),
            );
          } else {
            expect(result.breaker, 0);
          }
        }
      }
    }
  });

  test('invalid currents and correction factors never approve protection', () {
    for (final current in [-1.0, double.nan, double.infinity]) {
      final result = selectProtectionFor(outlet, current, 1);
      expect(result.valid, isFalse);
      expect(result.breaker, 0);
    }
    for (final factor in [0.0, -1.0, double.nan, double.infinity]) {
      expect(selectProtectionFor(outlet, 14.2, factor).valid, isFalse);
      expect(
        selectProtectionFor(outlet, 14.2, 1, temperatureFactor: factor).valid,
        isFalse,
      );
    }
  });

  testWidgets(
    'editing saves the circuit and closes safely; cancel preserves it',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1000, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const EletroDimensionaApp(splashDuration: Duration.zero),
      );
      await tester.pumpAndSettle();
      final edit = find.byKey(const ValueKey('edit-load-0'));
      await tester.scrollUntilVisible(
        edit,
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const PageStorageKey('dimensioner-scroll')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(edit);
      await tester.pumpAndSettle();
      final fields = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(TextField),
      );
      await tester.enterText(fields.first, 'Circuito revisado');
      await tester.enterText(fields.at(2), 'NaN');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(
        find.text('Preencha nome, quantidade e potência.'),
        findsOneWidget,
      );
      await tester.enterText(fields.at(2), '100');
      await tester.enterText(fields.last, '95,5');
      await tester.tap(find.text('Salvar alterações'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Circuito revisado'), findsOneWidget);
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(fields.last).controller!.text, '95.5');
      await tester.enterText(fields.first, 'Alteração cancelada');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Circuito revisado'), findsOneWidget);
      expect(find.text('Alteração cancelada'), findsNothing);
    },
  );
}
