import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/catalog.dart';
import 'package:eletro_dimensiona/qdc/models.dart';
import 'package:eletro_dimensiona/qdc/editor.dart';
import 'package:eletro_dimensiona/qdc/wire_form.dart';

void main() {
  test('12 single or 6 double breakers fit one row; next uses another', () {
    for (final poles in [1, 2]) {
      final d = QdcDesign();
      addTearDown(d.dispose);
      for (var i = 0; i < 12 ~/ poles; i++) {
        d.add(catalogPart('dj-${poles}p-32'));
      }
      expect(d.backingRailRows, [492.0]);
      for (final device in d.devices) {
        expect(
          device.rect.right,
          lessThanOrEqualTo(railStart + railUsableWidth),
        );
        expect(device.rect.left, greaterThanOrEqualTo(railStart));
      }
      d.add(catalogPart('dj-${poles}p-32'));
      expect(d.backingRailRows, [492.0, 752.0]);
    }
  });

  test('moving a breaker does not move the automatic backing rail', () {
    final d = QdcDesign();
    addTearDown(d.dispose);
    final id = d.add(catalogPart('dj-1p-16'));
    expect(d.backingRailRows, [492.0]);
    d.beginMove();
    d.move(id, const Offset(360, 1200));
    d.endMove(id, snap: false);
    expect(d.device(id)!.position, const Offset(360, 1200));
    expect(d.backingRailRows, [492.0]);
  });

  test(
    'terminal moves never add rails and twelve comb teeth align with poles',
    () {
      final d = QdcDesign();
      addTearDown(d.dispose);
      final breaker = d.add(catalogPart('dj-1p-16'));
      final before = d.backingRailRows;
      for (final partId in ['qdc-entrada', 'qdc-saida', 'conector-3']) {
        final id = d.add(catalogPart(partId));
        d.beginMove();
        d.move(id, const Offset(400, 2000));
        d.endMove(id);
        expect(d.backingRailRows, before);
        expect(d.device(id)!.position.dy, 2000);
        d.undo();
        expect(d.backingRailRows, before);
      }
      for (final partId in [
        'barramento-fase',
        'barramento-fase-2p',
        'barramento-fase-3p',
      ]) {
        final id = d.add(catalogPart(partId));
        final comb = d.device(id)!;
        expect(comb.terminals.length, 12);
        expect(comb.size.width, railUsableWidth);
        for (var i = 0; i < 12; i++) {
          expect(
            comb.terminals[i].dx,
            d.device(breaker)!.terminals.first.dx + i * moduleWidth,
          );
        }
      }
    },
  );

  testWidgets(
    'wire options only include placed devices; add entry and output',
    (t) async {
      await t.binding.setSurfaceSize(const Size(430, 1000));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final d = QdcDesign();
      addTearDown(d.dispose);
      d.add(catalogPart('dj-1p-16'));
      d.add(catalogPart('barramento-neutro'));
      await t.pumpWidget(MaterialApp(home: WireForm(design: d)));
      await t.pumpAndSettle();
      final options = t.widget<DropdownButton<String>>(
        find.descendant(
          of: find.byKey(const ValueKey('wire-from-device')),
          matching: find.byType(DropdownButton<String>),
        ),
      );
      expect(options.items!.map((i) => i.value).toList(), [
        '',
        ...d.connectableDevices.map((p) => p.id),
      ]);
      await t.tap(find.byKey(const ValueKey('wire-from-add-component')));
      await t.pumpAndSettle();
      await t.tap(find.text('Nova entrada'));
      await t.pumpAndSettle();
      final entry = d.devices.last;
      expect(entry.partId, 'qdc-entrada');
      final addOutput = find.byKey(const ValueKey('wire-to-add-component'));
      await t.ensureVisible(addOutput);
      await t.tap(addOutput);
      await t.pumpAndSettle();
      await t.tap(find.text('Nova saída'));
      await t.pumpAndSettle();
      final output = d.devices.last;
      expect(output.partId, 'qdc-saida');
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('save-wire')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byKey(const ValueKey('save-wire')));
      await t.pumpAndSettle();
      expect(d.wires.single.from.deviceId, entry.id);
      expect(d.wires.single.to.deviceId, output.id);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'catalog filters show combs or monopolar breakers and installed items',
    (t) async {
      await t.binding.setSurfaceSize(const Size(430, 1180));
      addTearDown(() => t.binding.setSurfaceSize(null));
      final d = QdcDesign();
      addTearDown(d.dispose);
      d.add(catalogPart('barramento-fase'));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: QdcEditor(
                design: d,
                catalog: qdcCatalog,
                onAddBudget: (_) {},
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      final filter = find.byKey(const ValueKey('qdc-part-filter'));
      await t.ensureVisible(filter);
      await t.tap(filter);
      await t.pumpAndSettle();
      await t.tap(find.text('Pentes de fase').last);
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('insert-barramento-fase')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('insert-dj-1p-16')), findsNothing);
      await t.ensureVisible(find.byKey(const ValueKey('qdc-only-installed')));
      await t.tap(find.byKey(const ValueKey('qdc-only-installed')));
      await t.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('insert-barramento-fase-2p')),
        findsNothing,
      );
      expect(
        find.byKey(const ValueKey('insert-barramento-fase')),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);
    },
  );
}
