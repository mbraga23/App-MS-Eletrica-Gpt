import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/budget/models.dart';
import 'package:eletro_dimensiona/budget/page.dart';
import 'package:eletro_dimensiona/budget/pdf_export.dart';
import 'package:eletro_dimensiona/catalog.dart';
import 'package:eletro_dimensiona/main.dart';
import 'package:eletro_dimensiona/qdc/editor.dart';

void main() {
  testWidgets('preview actual six-tab app', (tester) async {
    if (!const bool.fromEnvironment('QDC_PREVIEW')) return;
    await tester.runAsync(() async {
      final font = File('C:/Windows/Fonts/arial.ttf');
      if (await font.exists()) {
        await (FontLoader(
          'Roboto',
        )..addFont(font.readAsBytes().then(ByteData.sublistView))).load();
      }
      final icon = File(
        'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
      );
      if (await icon.exists()) {
        await (FontLoader(
          'MaterialIcons',
        )..addFont(icon.readAsBytes().then(ByteData.sublistView))).load();
      }
    });
    await tester.binding.setSurfaceSize(const Size(430, 1180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const EletroDimensionaApp(splashDuration: Duration.zero),
      ),
    );
    await tester.pumpAndSettle();
    for (final tab in ['QDC', 'Clientes', 'Orçamento']) {
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 1.5);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        final dir = Directory('output/preview')..createSync(recursive: true);
        File(
          '${dir.path}/${tab == 'QDC'
              ? 'qdc-1.4'
              : tab == 'Clientes'
              ? 'cliente-1.4'
              : 'orcamento-1.4'}.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
    }
    expect(tester.takeException(), isNull);
  });

  test('Somente itens lançados e arredondamento em centavos', () {
    final q = QuoteController();
    addTearDown(q.dispose);
    expect(q.lines, isEmpty);
    q.addManual(name: 'Cabo', unit: 'm', quantity: 1.005, price: 1);
    expect(q.total, 1.01);
    q.addManual(name: 'Serviço', unit: 'h', quantity: 2.5, price: 70.15);
    expect(q.total, 176.39);
    q.remove(q.lines.first);
    expect(q.total, 175.38);
    expect(money(1234.56), 'R\$ 1.234,56');
    expect(quantityPt(1.005), '1,005');
  });
  test(
    'Rejeita preços inválidos sem transformar erro de digitação em preço',
    () {
      for (final s in [
        '1.2.3,00',
        '1.2345',
        '1 2',
        '-20',
        '1e3',
        'Infinity',
        'NaN',
        '0xA',
      ]) {
        expect(parseDecimal(s), isNull);
      }
      expect(parseDecimal('1.234,56'), 1234.56);
      expect(parseDecimal('12.50'), 12.5);
      expect(parseDecimal('0,015', decimals: 3), .015);
    },
  );
  testWidgets('Seis abas e orçamento independente do QDC', (tester) async {
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      const EletroDimensionaApp(splashDuration: Duration.zero),
    );
    await tester.pumpAndSettle();
    expect(tester.widget<TabBar>(find.byType(TabBar)).tabs.length, 6);
    Future<void> change(String name) async {
      await tester.tap(find.widgetWithText(Tab, name));
      await tester.pumpAndSettle();
    }

    await change('Orçamento');
    final c = tester.widget<BudgetPage>(find.byType(BudgetPage)).controller;
    expect(c.lines, isEmpty);
    expect(find.text('Catálogo'), findsNothing);
    c.addManual(name: 'Cabo', unit: 'm', quantity: 22.5, price: 8.4);
    await tester.pumpAndSettle();
    await change('QDC');
    final design = tester.widget<QdcEditor>(find.byType(QdcEditor)).design;
    final inserted = design.add(catalogPart('barramento-fase-3p'));
    await tester.pumpAndSettle();
    await change('Orçamento');
    expect(c.lines.single.quantity, 22.5);
    expect(c.total, 189);
    c.clearAll();
    design.removeDevice(inserted);
    await tester.pumpAndSettle();
    expect(c.lines, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('budget edit accepts decimal quantity and localized price', (
    tester,
  ) async {
    final c = QuoteController();
    addTearDown(c.dispose);
    c.addManual(name: 'Cabo', unit: 'm', quantity: 1, price: 2);
    await tester.binding.setSurfaceSize(const Size(430, 950));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: BudgetPage(controller: c)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('edit-manual-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('edit-manual-0')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('budget-quantity')),
      '2,75',
    );
    await tester.enterText(find.byKey(const ValueKey('budget-price')), '12,50');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(c.lines.single.quantity, 2.75);
    expect(c.lines.single.price, 12.5);
    expect(c.total, 34.38);
    expect(tester.takeException(), isNull);
  });

  test('actual offline PDF export paginates a long quote', () async {
    final c = QuoteController()
      ..project = 'Orçamento de teste - reforma elétrica'
      ..client = 'Cliente demonstrativo'
      ..clientDocument = '00.000.000/0000-00'
      ..clientPhone = '(11) 98888-7777'
      ..clientEmail = 'cliente@example.com'
      ..clientAddress = 'Rua Demonstrativa, 100'
      ..clientCity = 'São Paulo / SP'
      ..clientNotes = 'Acesso pelo portão lateral.'
      ..company = 'Instalações Elétricas - exemplo'
      ..contact = '(00) 00000-0000';
    addTearDown(c.dispose);
    for (var i = 0; i < 72; i++) {
      c.addManual(
        name: i % 3 == 0
            ? 'Disjuntor tripolar curva C - proteção do circuito ${i + 1}'
            : 'Cabo flexível de cobre 2,5 mm² - circuito ${i + 1}',
        unit: i % 3 == 0 ? 'un.' : 'm',
        quantity: 1.25 + i,
        price: 12.3,
        note:
            'Descrição detalhada para conferir a quebra de linha, a unidade e os preços. '
            'Modelo e instalação sujeitos à revisão do responsável técnico.',
      );
    }
    c.notes =
        'Condição comercial demonstrativa. Não é uma proposta real.\n'
        'Pagamento e prazo de execução a combinar. Confirmar materiais antes da compra.';
    final bytes = await buildQuotePdf(c.snapshot());
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    final folder = Directory('output/pdf')..createSync(recursive: true);
    File(
      '${folder.path}/orcamento-teste-paginacao.pdf',
    ).writeAsBytesSync(bytes);
    File('${folder.path}/total-esperado.txt').writeAsStringSync(money(c.total));
    expect(bytes.length, greaterThan(4000));
  });
}
