import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/main.dart';
import 'package:eletro_dimensiona/qdc/models.dart';
import 'package:eletro_dimensiona/qdc/editor.dart';
import 'package:eletro_dimensiona/qdc/wire_form.dart';
import 'package:eletro_dimensiona/budget/page.dart';
import 'package:eletro_dimensiona/guide/content.dart';
import 'package:eletro_dimensiona/guide/page.dart';
import 'package:eletro_dimensiona/guide/illustrations.dart';

Future<void> mobile(WidgetTester t, {double width = 390}) async {
  await t.binding.setSurfaceSize(Size(width, 950));
  addTearDown(() => t.binding.setSurfaceSize(null));
}

Finder formScroll() => find
    .descendant(of: find.byType(WireForm), matching: find.byType(Scrollable))
    .first;

Future<void> select(WidgetTester t, String key, String label) async {
  final target = find.byKey(ValueKey(key));
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
  await t.ensureVisible(find.text(label).last);
  await t.tap(find.text(label).last);
  await t.pumpAndSettle();
}

String itemLabel(QdcDesign d, String id) =>
    '${d.device(id)!.label} · item ${d.devices.indexWhere((v) => v.id == id) + 1}';
Future<void> save(WidgetTester t) async {
  await t.scrollUntilVisible(
    find.byKey(const ValueKey('save-wire')),
    220,
    scrollable: formScroll(),
  );
  await t.tap(find.byKey(const ValueKey('save-wire')));
  await t.pumpAndSettle();
}

Future<void> previewFonts(WidgetTester t) => t.runAsync(() async {
  for (final pair in [
    ('Roboto', 'C:/Windows/Fonts/arial.ttf'),
    ('MaterialIcons', 'build/unit_test_assets/fonts/MaterialIcons-Regular.otf'),
  ]) {
    final f = File(pair.$2);
    if (f.existsSync()) {
      await (FontLoader(
        pair.$1,
      )..addFont(f.readAsBytes().then(ByteData.sublistView))).load();
    }
  }
});

Future<void> screenshot(WidgetTester t, GlobalKey key, String name) =>
    t.runAsync(() async {
      final img =
          await (key.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1.5);
      final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
      Directory('output/preview/1.4').createSync(recursive: true);
      File(
        'output/preview/1.4/$name.png',
      ).writeAsBytesSync(bytes!.buffer.asUint8List());
      img.dispose();
    });

void main() {
  testWidgets(
    'edit endpoints from wire list, preserve route and sync budget, undo restores',
    (t) async {
      await mobile(t);
      await t.pumpWidget(
        const EletroDimensionaApp(splashDuration: Duration.zero),
      );
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(Tab, 'QDC'));
      await t.pumpAndSettle();
      final d = t.widget<QdcEditor>(find.byType(QdcEditor)).design;
      final old = d.wires.first;
      await t.scrollUntilVisible(
        find.text('${d.wires.length} fios'),
        220,
        scrollable: find.byType(Scrollable).last,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('${d.wires.length} fios'));
      await t.pumpAndSettle();
      await t.tap(find.byKey(ValueKey('wire-row-${old.id}')));
      await t.pumpAndSettle();
      await select(t, 'wire-from-device', itemLabel(d, 'earth'));
      await select(t, 'wire-from-port-earth', 'Borne 5');
      await select(t, 'wire-to-device', itemLabel(d, 'neutral'));
      await select(t, 'wire-to-port-neutral', 'Borne 6');
      await t.ensureVisible(find.text('Azul'));
      await t.tap(find.text('Azul'));
      await t.pumpAndSettle();
      await select(t, 'wire-section', '6,0');
      await t.enterText(find.byKey(const ValueKey('wire-length')), '2,75');
      await save(t);
      expect(find.text('Ligações do desenho'), findsOneWidget);
      final edited = d.wire(old.id)!;
      expect(edited.from, const PortRef('earth', 4));
      expect(edited.to, const PortRef('neutral', 5));
      expect(edited.color, wireBlue);
      expect(edited.lengthMeters, 2.75);
      expect(edited.section, 6);
      expect(edited.via, old.via);
      expect(find.textContaining('PE · Borne 5 > N · Borne 6'), findsOneWidget);
      Navigator.pop(t.element(find.text('Ligações do desenho')));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(Tab, 'Orçamento'));
      await t.pumpAndSettle();
      final c = t.widget<BudgetPage>(find.byType(BudgetPage)).controller;
      expect(
        c.lines.any((l) => l.id.startsWith('cabo-') && l.qdc == 2.75),
        isTrue,
      );
      d.undo();
      await t.pumpAndSettle();
      expect(d.wire(old.id)!.from, old.from);
      expect(d.wire(old.id)!.lengthMeters, old.lengthMeters);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'new list connection rejects same port and duplicate, supports free endpoint, single undo',
    (t) async {
      await mobile(t);
      final d = QdcDesign()..seed(['Luz']);
      addTearDown(d.dispose);
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => openWireForm(context, d),
                child: const Text('Nova ligação'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('Nova ligação'));
      await t.pumpAndSettle();
      await select(t, 'wire-to-device', itemLabel(d, 'supply-1'));
      await save(t);
      expect(
        find.textContaining('não podem ser o mesmo borne'),
        findsOneWidget,
      );
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('wire-to-device')),
        -250,
        scrollable: formScroll(),
      );
      await select(t, 'wire-to-device', itemLabel(d, 'main'));
      await save(t);
      expect(find.textContaining('Já existe um fio'), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('wire-to-device')),
        -250,
        scrollable: formScroll(),
      );
      await select(t, 'wire-to-device', 'Ponta livre (sem componente)');
      await t.enterText(find.byKey(const ValueKey('wire-length')), '-2');
      await save(t);
      expect(find.text('Informe um número ≥ 0.'), findsOneWidget);
      await t.enterText(find.byKey(const ValueKey('wire-length')), '1,5');
      final n = d.wires.length;
      await save(t);
      expect(d.wires.length, n + 1);
      expect(d.wires.last.to.isFree, isTrue);
      expect(d.wires.last.lengthMeters, 1.5);
      d.undo();
      expect(d.wires.length, n);
      expect(t.takeException(), isNull);
    },
  );

  test(
    'guide contains 25 distinct illustrated, referenced and complete cases',
    () {
      expect(homeCases.length, 25);
      expect(homeCases.map((c) => c.id).toSet().length, 25);
      expect(homeCases.map((c) => c.scene).toSet().length, 25);
      expect(homeCases.map((c) => c.id), List.generate(25, (i) => i + 1));
      for (final c in homeCases) {
        expect(c.title.length, greaterThan(12));
        expect(c.symptom.length, greaterThan(40));
        expect(c.explanation.length, greaterThan(80));
        expect(c.causes.length, greaterThanOrEqualTo(3));
        expect(c.observe.length, greaterThan(40));
        expect(c.professional.length, greaterThan(40));
        expect(c.avoid.length, greaterThan(30));
        expect(c.sources, isNotEmpty);
        for (final source in c.sources) {
          expect(guideSources.containsKey(source), isTrue);
          expect(Uri.parse(guideSources[source]!.url).scheme, 'https');
        }
      }
    },
  );

  testWidgets(
    'guide searches without accents, navigates cases, sources survive scrolling',
    (t) async {
      await mobile(t, width: 360);
      await t.pumpWidget(
        const EletroDimensionaApp(splashDuration: Duration.zero),
      );
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(Tab, 'Guia 25'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('guide-search')), 'chuveiro');
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('guide-case-22')),
        240,
        scrollable: find
            .descendant(
              of: find.byType(ResidentialGuidePage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await t.pumpAndSettle();
      await t.tap(find.byKey(const ValueKey('guide-case-22')));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('case-title-22')), findsOneWidget);
      await t.tap(find.byTooltip('Próximo caso'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('case-title-23')), findsOneWidget);
      final scroll = find
          .descendant(
            of: find.byType(GuideCasePage),
            matching: find.byType(Scrollable),
          )
          .first;
      await t.scrollUntilVisible(
        find.text('Fontes para consulta'),
        450,
        scrollable: scroll,
      );
      await t.tap(find.text('Fontes para consulta'));
      await t.pumpAndSettle();
      final position = t.state<ScrollableState>(scroll).position;
      position.jumpTo(0);
      await t.pumpAndSettle();
      position.jumpTo(position.maxScrollExtent);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      await t.tap(find.byTooltip('Caso anterior'));
      await t.pumpAndSettle();
      expect(find.byKey(const ValueKey('case-title-22')), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      final list = t
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byType(ResidentialGuidePage),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position;
      list.jumpTo(0);
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const ValueKey('guide-search')), 'isolacao');
      await t.pumpAndSettle();
      expect(
        t.widget<Text>(find.byKey(const ValueKey('guide-count'))).data,
        isNot('0 de 25 casos'),
      );
      await t.enterText(
        find.byKey(const ValueKey('guide-search')),
        'zzzzinexistente',
      );
      await t.pumpAndSettle();
      expect(find.text('0 de 25 casos'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('preview all 25 illustrations, guide mobile and wire form', (
    t,
  ) async {
    if (!const bool.fromEnvironment('GUIDE_PREVIEW')) return;
    await previewFonts(t);
    await t.runAsync(() async {
      Directory('output/preview/1.4/cases').createSync(recursive: true);
      for (final topic in homeCases) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..scale(2);
        CaseIllustration(topic).paint(canvas, const Size(620, 360));
        final picture = recorder.endRecording();
        final img = await picture.toImage(1240, 720);
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          'output/preview/1.4/cases/case-${topic.id.toString().padLeft(2, '0')}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
        picture.dispose();
      }
      for (var group = 0; group < 2; group++) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final subset = homeCases.skip(group * 15).take(15).toList();
        for (var i = 0; i < subset.length; i++) {
          canvas.save();
          canvas.translate((i % 3) * 620.0, (i ~/ 3) * 360.0);
          CaseIllustration(subset[i]).paint(canvas, const Size(620, 360));
          canvas.restore();
        }
        final picture = recorder.endRecording();
        final img = await picture.toImage(
          1860,
          ((subset.length / 3).ceil()) * 360,
        );
        final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
        File(
          'output/preview/1.4/contact-${group + 1}.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        img.dispose();
        picture.dispose();
      }
    });
    await mobile(t);
    final key = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: key,
        child: const EletroDimensionaApp(splashDuration: Duration.zero),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(Tab, 'Guia 25'));
    await t.pumpAndSettle();
    await screenshot(t, key, 'guia');
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('guide-case-1')),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ResidentialGuidePage),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await t.tap(find.byKey(const ValueKey('guide-case-1')));
    await t.pumpAndSettle();
    await screenshot(t, key, 'caso-detalhes');
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(Tab, 'QDC'));
    await t.pumpAndSettle();
    final d = t.widget<QdcEditor>(find.byType(QdcEditor)).design;
    await t.scrollUntilVisible(
      find.text('${d.wires.length} fios'),
      220,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('${d.wires.length} fios'));
    await t.pumpAndSettle();
    await screenshot(t, key, 'lista-fios');
    await t.tap(find.byKey(ValueKey('wire-row-${d.wires.first.id}')));
    await t.pumpAndSettle();
    await screenshot(t, key, 'editar-fio');
    expect(t.takeException(), isNull);
  });
}
