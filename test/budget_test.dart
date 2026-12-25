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

MaterialInput material(
  String id,
  double n, {
  bool cable = false,
  bool pending = false,
}) => MaterialInput(
  id: id,
  name: id,
  unit: cable ? 'm' : 'un.',
  quantity: n,
  price: 10,
  additive: cable,
  pending: pending,
);

void main() {
  testWidgets('preview actual five-tab app', (tester) async {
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
    for (final tab in ['QDC', 'Cliente', 'Orçamento']) {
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
              : tab == 'Cliente'
              ? 'cliente-1.4'
              : 'orcamento-1.4'}.png',
        ).writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
    }
    expect(tester.takeException(), isNull);
  });

  test(
    'budget synchronizes without duplication, preserves edits/exclusions, decimal totals',
    () {
      final c = QuoteController();
      addTearDown(c.dispose);
      final a = [material('dj', 3), material('cabo', 12.5, cable: true)];
      final b = [material('dj', 2), material('cabo', 2.25, cable: true)];
      c.synchronize(a, b);
      c.synchronize(a, b);
      expect(c.lines.first.quantity, 3);
      expect(c.lines.last.quantity, 14.75);
      c.edit(
        c.lines.first,
        const QuoteEdit(
          name: 'Disjuntor personalizado',
          unit: 'un.',
          price: 23.45,
          quantity: 7.5,
          note: 'Minha observação',
        ),
      );
      c.synchronize([material('dj', 5)], b);
      expect(c.lines.first.quantity, 7.5);
      expect(c.lines.first.price, 23.45);
      c.remove(c.lines.first);
      c.synchronize(a, b);
      expect(c.lines.any((l) => l.id == 'dj'), isFalse);
      c.restoreExcluded();
      expect(c.lines.first.name, 'Disjuntor personalizado');
      c.resetLine(c.lines.first);
      expect(c.lines.first.quantity, 3);
      c.setSumSources(true);
      expect(c.lines.first.quantity, 5);
      c.addManual(name: 'Mão de obra', unit: 'h', quantity: 2.5, price: 70.15);
      c.synchronize([], []);
      expect(c.lines.length, 1);
      expect(c.total, 175.38);
      expect(parseDecimal('1.234,56'), 1234.56);
      expect(parseDecimal('-2'), isNull);
      expect(parseDecimal('NaN'), isNull);
      expect(parseDecimal('Infinity'), isNull);
      expect(money(1234.56), 'R\$ 1.234,56');
    },
  );

  test(
    'unmeasured panel cable stays pending when combined with circuit cable',
    () {
      final c = QuoteController();
      addTearDown(c.dispose);
      c.synchronize(
        [material('cabo', 30, cable: true)],
        [material('cabo', 0, cable: true, pending: true)],
      );
      expect(c.lines.single.quantity, 30);
      expect(c.lines.single.pending, isTrue);
      c.synchronize(
        [material('cabo', 30, cable: true)],
        [material('cabo', 2.5, cable: true)],
      );
      expect(c.lines.single.quantity, 32.5);
      expect(c.lines.single.pending, isFalse);
    },
  );

  testWidgets(
    'five adjacent tabs, automatic sources, live QDC removal and manual price preserved',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(430, 950));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        const EletroDimensionaApp(splashDuration: Duration.zero),
      );
      await tester.pumpAndSettle();
      expect(tester.widget<TabBar>(find.byType(TabBar)).tabs.length, 5);
      await tester.tap(find.widgetWithText(Tab, 'Orçamento'));
      await tester.pumpAndSettle();
      final c = tester.widget<BudgetPage>(find.byType(BudgetPage)).controller;
      expect(c.lines.any((l) => l.dimensioner > 0), isTrue);
      expect(c.lines.any((l) => l.qdc > 0), isTrue);
      final cable = c.lines.firstWhere((l) => l.id.startsWith('cabo-'));
      c.edit(
        cable,
        QuoteEdit(
          name: cable.name,
          unit: 'm',
          quantity: 22.5,
          price: 8.4,
          note: 'Edição mantida',
        ),
      );
      await tester.pump();
      await tester.tap(find.widgetWithText(Tab, 'QDC'));
      await tester.pumpAndSettle();
      final design = tester.widget<QdcEditor>(find.byType(QdcEditor)).design;
      final inserted = design.add(catalogPart('barramento-fase-3p'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(Tab, 'Orçamento'));
      await tester.pumpAndSettle();
      expect(c.lines.any((l) => l.id == 'barramento-fase-3p'), isTrue);
      expect(c.lines.firstWhere((l) => l.id == cable.id).quantity, 22.5);
      design.removeDevice(inserted);
      await tester.pumpAndSettle();
      expect(c.lines.any((l) => l.id == 'barramento-fase-3p'), isFalse);
      expect(tester.takeException(), isNull);
    },
  );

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
        home: Scaffold(
          body: BudgetPage(
            controller: c,
            catalog: qdcCatalog,
            onConductorsChanged: (_) {},
            hasCalculation: true,
          ),
        ),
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
