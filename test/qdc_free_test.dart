import 'package:flutter/material.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/catalog.dart';
import 'package:eletro_dimensiona/qdc/models.dart';
import 'package:eletro_dimensiona/qdc/editor.dart';
import 'package:eletro_dimensiona/qdc/painter.dart';

void main() {
  test('free endpoints, N-PE warning, editable routing and undo', () {
    final d = QdcDesign()..seed([]);
    addTearDown(d.dispose);
    expect(
      d.connect(
        const PortRef.free(Offset(40, 700)),
        const PortRef('neutral', 0),
        wireBlue,
        via: const [Offset(300, 750), Offset(450, 600)],
      ),
      isTrue,
    );
    final w = d.wires.last;
    expect(wirePoints(d, w).first, const Offset(40, 700));
    expect(wirePoints(d, w).last, d.port(const PortRef('neutral', 0)));
    d.beginMove();
    d.updateWire(w.copyWith(via: const [Offset(200, 680)]), remember: false);
    d.endWireEdit();
    d.undo();
    expect(d.wires.last.via, w.via);
    expect(
      d.connect(
        const PortRef('neutral', 3),
        const PortRef('earth', 3),
        wireBlue,
      ),
      isTrue,
    );
    expect(d.hasNeutralEarthLink, isTrue);
    d.removeWire(d.wires.last.id);
    expect(d.hasNeutralEarthLink, isFalse);
    expect(
      d.connect(
        const PortRef('earth', 1),
        const PortRef('earth', 5),
        wireGreen,
      ),
      isTrue,
    );
  });

  test(
    '1/2/3 phase combs and breakers, IDR 2/4P, replacement remaps lower poles',
    () {
      final d = QdcDesign()..seed([]);
      addTearDown(d.dispose);
      for (final p in [1, 2, 3]) {
        final id = d.add(catalogPart('dj-${p}p-32'));
        expect(d.device(id)!.poles, p);
        expect(d.device(id)!.terminals.length, p * 2);
        expect(d.device(id)!.size.width, p * moduleWidth);
        d.replaceDevice(
          'phase',
          catalogPart(p == 1 ? 'barramento-fase' : 'barramento-fase-${p}p'),
        );
        expect(d.device('phase')!.poles, p);
      }
      d.connect(
        const PortRef('main', 3),
        const PortRef.free(Offset(15, 780)),
        wireBlue,
      );
      final id = d.wires.last.id;
      d.replaceDevice('main', catalogPart('dj-3p-32'));
      expect(d.wire(id)!.from.index, 4); // second bottom pole, not top pole #4.
      d.connect(
        const PortRef('main', 2),
        const PortRef.free(Offset(30, 780)),
        wireRed,
      );
      final lostId = d.wires.last.id;
      expect(
        d.wiresLostByReplacement('main', catalogPart('dj-2p-32')),
        greaterThan(0),
      );
      d.replaceDevice('main', catalogPart('dj-2p-32'));
      expect(d.wire(lostId), isNull);
      d.undo();
      expect(d.wire(lostId), isNotNull);
      d.replaceDevice('idr', catalogPart('idr-2p-40'));
      expect(d.device('idr')!.rating, '40 A');
      expect(d.device('idr')!.poles, 2);
      for (final w in d.wires) {
        expect(d.port(w.from), isNotNull);
        expect(d.port(w.to), isNotNull);
      }
    },
  );

  testWidgets('draw free cable then drag its route and undo on mobile', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 1180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final d = QdcDesign()..seed([]);
    addTearDown(d.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: QdcEditor(
              design: d,
              catalog: qdcCatalog,
              onAddBudget: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Offset screen(Offset p) =>
        (tester.renderObject(find.byKey(const ValueKey('qdc-artwork')))
                as RenderBox)
            .localToGlobal(p);
    await tester.tap(find.text('Fios'));
    await tester.pumpAndSettle();
    final n = d.wires.length;
    await tester.dragFrom(
      screen(const Offset(40, 710)),
      screen(const Offset(480, 710)) - screen(const Offset(40, 710)),
    );
    await tester.pumpAndSettle();
    expect(d.wires.length, n + 1);
    final w = d.wires.last;
    expect(w.from.isFree, isTrue);
    expect(w.to.isFree, isTrue);
    await tester.tap(find.text('Traçado'));
    await tester.pumpAndSettle();
    final path = wirePoints(d, w);
    await tester.tapAt(screen(Offset(250, path[1].dy)));
    await tester.pumpAndSettle();
    final target = path[1] + const Offset(35, 45);
    await tester.dragFrom(screen(path[1]), screen(target) - screen(path[1]));
    await tester.pumpAndSettle();
    expect(d.wire(w.id)!.via, isNotEmpty);
    expect(d.wire(w.id)!.via.first.dx, closeTo(target.dx, 1));
    await tester.tap(find.byTooltip('Desfazer'));
    await tester.pumpAndSettle();
    expect(d.wire(w.id)!.via, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tap multiple waypoints and finalize a free endpoint', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(430, 1180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final d = QdcDesign()..seed([]);
    addTearDown(d.dispose);
    await tester.pumpWidget(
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
    await tester.pumpAndSettle();
    Offset screen(Offset p) =>
        (tester.renderObject(find.byKey(const ValueKey('qdc-artwork')))
                as RenderBox)
            .localToGlobal(p);
    await tester.tap(find.text('Fios'));
    await tester.pumpAndSettle();
    for (final point in [
      const Offset(80, 650),
      const Offset(200, 720),
      const Offset(450, 680),
    ]) {
      await tester.tapAt(screen(point));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Finalizar ponta livre'));
    await tester.pumpAndSettle();
    expect(d.wires.last.from.isFree, isTrue);
    expect(d.wires.last.to.isFree, isTrue);
    expect(d.wires.last.via.length, 1);
    expect(d.wires.last.via.single.dx, closeTo(200, .1));
    expect(tester.takeException(), isNull);
  });
}
