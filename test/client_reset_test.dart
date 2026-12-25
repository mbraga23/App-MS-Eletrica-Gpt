import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/budget/models.dart';
import 'package:eletro_dimensiona/budget/page.dart';
import 'package:eletro_dimensiona/client/page.dart';
import 'package:eletro_dimensiona/main.dart';
import 'package:eletro_dimensiona/qdc/models.dart';

MaterialInput source(String id) =>
    MaterialInput(id: id, name: id, unit: 'un.', quantity: 1, price: 10);

void main() {
  test('QDC and budget clear operations preserve undo and client data', () {
    final design = QdcDesign()..seed(['Luz']);
    addTearDown(design.dispose);
    final deviceCount = design.devices.length;
    final wireCount = design.wires.length;
    design.clearAll();
    expect(design.devices, isEmpty);
    expect(design.wires, isEmpty);
    design.undo();
    expect(design.devices.length, deviceCount);
    expect(design.wires.length, wireCount);

    final quote = QuoteController()
      ..contact = '(11) 3333-2222'
      ..synchronize([source('dimensioner')], [source('qdc')], notify: false);
    addTearDown(quote.dispose);
    quote.updateClient(
      name: 'Maria da Silva',
      document: '000.000.000-00',
      email: 'maria@example.com',
      phone: '(11) 99999-0000',
      address: 'Rua A, 10',
      city: 'São Paulo / SP',
      notes: 'Falar à tarde.',
    );
    quote.addManual(name: 'Mão de obra', unit: 'h', quantity: 1, price: 50);
    quote.clearAll();
    expect(quote.lines, isEmpty);
    expect(quote.client, 'Maria da Silva');
    expect(quote.clientDocument, '000.000.000-00');
    expect(quote.clientPhone, '(11) 99999-0000');
    expect(quote.contact, '(11) 3333-2222');
    expect(quote.clientEmail, 'maria@example.com');
    expect(quote.clientAddress, 'Rua A, 10');
    expect(quote.clientCity, 'São Paulo / SP');
    expect(quote.clientNotes, 'Falar à tarde.');
    quote.restoreExcluded();
    expect(
      quote.lines.map((line) => line.id),
      containsAll(['dimensioner', 'qdc']),
    );
  });

  testWidgets('client fields become part of the quote snapshot', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const EletroDimensionaApp(splashDuration: Duration.zero),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, 'Cliente'));
    await tester.pumpAndSettle();

    Future<void> fill(String label, String value) async {
      final field = find.byKey(ValueKey('client-field-$label'));
      await tester.ensureVisible(field);
      await tester.enterText(field, value);
    }

    await fill('Nome do cliente', 'João da Silva');
    await fill('CPF / CNPJ', '111.222.333-44');
    await fill('Telefone / WhatsApp', '(11) 98888-7777');
    await fill('E-mail', 'joao@example.com');
    await fill('Rua, número, bairro e complemento', 'Rua B, 25 - Centro');
    await fill('Cidade / UF', 'Campinas / SP');
    await fill('Observações sobre o cliente ou a obra', 'Agendar pela manhã.');
    final quote = tester.widget<ClientPage>(find.byType(ClientPage)).quote;
    final snapshot = quote.snapshot();
    expect(snapshot.client, 'João da Silva');
    expect(snapshot.clientDocument, '111.222.333-44');
    expect(snapshot.clientEmail, 'joao@example.com');
    expect(snapshot.clientPhone, '(11) 98888-7777');
    expect(snapshot.contact, isEmpty);
    expect(snapshot.clientAddress, 'Rua B, 25 - Centro');
    expect(snapshot.clientCity, 'Campinas / SP');
    expect(snapshot.clientNotes, 'Agendar pela manhã.');
    expect(tester.takeException(), isNull);
  });

  testWidgets('dimensioner, QDC and budget expose confirmed clear buttons', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const EletroDimensionaApp(splashDuration: Duration.zero),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('clear-dimensioner')));
    await tester.tap(find.byKey(const ValueKey('clear-dimensioner')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar circuitos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.textContaining('Nenhum circuito lançado'),
      260,
      scrollable: find
          .descendant(
            of: find.byKey(const PageStorageKey('dimensioner-scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.textContaining('Nenhum circuito lançado'), findsOneWidget);

    await tester.tap(find.widgetWithText(Tab, 'QDC'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('clear-qdc')));
    expect(
      find.widgetWithText(DropdownButtonFormField<String>, '24 módulos'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('clear-qdc')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar QDC').last);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('0 módulos de proteção desenhados.'),
      findsOneWidget,
    );
    expect(
      find.widgetWithText(DropdownButtonFormField<String>, '24 módulos'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(Tab, 'Orçamento'));
    await tester.pumpAndSettle();
    final budget = tester.widget<BudgetPage>(find.byType(BudgetPage));
    budget.controller.addManual(
      name: 'Serviço de teste',
      unit: 'un.',
      quantity: 1,
      price: 10,
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('clear-budget')));
    await tester.tap(find.byKey(const ValueKey('clear-budget')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apagar itens').last);
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Nenhum item no orçamento. Inclua peças no QDC ou adicione itens manuais.',
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<TextButton>(find.byKey(const ValueKey('clear-budget')))
          .onPressed,
      isNull,
    );
    expect(tester.takeException(), isNull);
  });
}
