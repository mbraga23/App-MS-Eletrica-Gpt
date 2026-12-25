import 'dart:io';
import 'dart:math' as math;
import 'package:eletro_dimensiona/main.dart';
import 'package:eletro_dimensiona/budget/models.dart';
import 'package:eletro_dimensiona/budget/pdf_export.dart';
import 'package:eletro_dimensiona/wallbox/model.dart';
import 'package:eletro_dimensiona/wallbox/report.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Inspection fixture() {
  final w = Inspection()
    ..model = 'Modelo demonstrativo'
    ..three = false
    ..technician = 'Equipe de teste'
    ..reference = 'Dados sintéticos'
    ..section = 'Exemplo';
  w.fields.addAll({
    Input.power: '7,04',
    Input.voltage: '220',
    Input.factor: '1',
    Input.plate: '32',
    Input.available: '30',
    Input.breaker: '40',
    Input.base: '40',
    Input.temp: '1',
    Input.group: '0,8',
    Input.length: '10',
    Input.resistance: '3',
    Input.reactance: '0',
    Input.limit: '0,5',
  });
  return w;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Valores ausentes ou inválidos permanecem pendentes', () {
    final w = Inspection();
    expect(w.summary, 'Conferência incompleta');
    expect(w.drop, isNull);
    for (final s in ['NaN', 'Infinity', '1,9', '-1', '0', '1e1', '0.5.0']) {
      expect(Input.factor.parse(s), isNull);
    }
    expect(Input.reactance.parse('0'), 0);
    expect(Input.plate.parse('0'), isNull);
  });
  test('Compara corrente, capacidade e queda sem aprovar a instalação', () {
    final w = fixture();
    expect(w.load, 32);
    expect(w.capacity, 32);
    expect(w.drop, closeTo(1.92 * 100 / 220, 1e-8));
    expect(w.alerts, hasLength(3));
    w.three = true;
    expect(w.load, closeTo(32 / math.sqrt(3), 1e-8));
    expect(w.demand, 32);
    expect(w.drop, closeTo(math.sqrt(3) * 32 * .01 * 3 * 100 / 220, 1e-8));
    w.fields[Input.plate] = '';
    expect(w.demand, isNull);
    expect(w.drop, isNull);
  });
  test('Orçar duas vezes preserva edição e não duplica o serviço', () {
    final q = QuoteController();
    q.synchronize([
      const MaterialInput(
        id: 'a',
        name: 'Exemplo',
        unit: 'un',
        quantity: 3,
        price: 100,
      ),
    ], []);
    q.includeWallbox('Estação de teste');
    expect(q.snapshot().pending, 1);
    q.edit(
      q.lines.single,
      const QuoteEdit(name: 'Serviço', unit: 'un', price: 123.45, note: ''),
    );
    q.includeWallbox('Estação de teste');
    expect(q.snapshot().lines, hasLength(1));
    expect(q.total, 123.45);
    q.setManualOnly(false);
    expect(q.total, 423.45);
    q.setManualOnly(true);
    q.clearAll();
    expect(q.lines, isEmpty);
    q.setManualOnly(false);
    expect(q.lines.single.name, 'Exemplo');
    q.dispose();
  });
  test('Produz a ficha e a proposta em arquivos separados', () async {
    final q = QuoteController()
      ..client = 'Demonstração'
      ..project = 'Recarga • teste'
      ..includeWallbox('Modelo de teste');
    final w = fixture()..notes = 'Simulação para testes. Sem validade técnica.';
    w.checks.first = CheckState.fix;
    final dir = Directory('output/pdf')..createSync(recursive: true);
    final field = await inspectionPdf(w, q.snapshot()),
        quote = await buildQuotePdf(q.snapshot());
    for (final b in [field, quote]) {
      expect(String.fromCharCodes(b.take(4)), '%PDF');
    }
    File('${dir.path}/vistoria-teste.pdf').writeAsBytesSync(field);
    File('${dir.path}/proposta-teste.pdf').writeAsBytesSync(quote);
    q.dispose();
  });
  testWidgets(
    'Celular • preenche vistoria, abre proposta e volta à mesma ficha',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const EletroDimensionaApp(splashDuration: Duration.zero),
      );
      await tester.pumpAndSettle();
      Future<void> tapKey(String key) async {
        final f = find.byKey(ValueKey(key));
        await tester.ensureVisible(f);
        await tester.pumpAndSettle();
        await tester.tap(f);
        await tester.pumpAndSettle();
      }

      await tapKey('wallbox');
      await tester.enterText(
        find.byKey(const ValueKey('wb-Marca e modelo')),
        'Wallbox de teste',
      );
      await tester.pumpAndSettle();
      await tapKey('check-0-fix');
      expect(find.text('Revisão necessária'), findsOneWidget);
      await tapKey('wb-quote');
      expect(find.byKey(const ValueKey('budget-total')), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(find.byKey(const ValueKey('manual-only')))
            .value,
        isTrue,
      );
      await tapKey('wallbox');
      expect(find.text('Wallbox de teste'), findsOneWidget);
      expect(find.text('Revisão necessária'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
