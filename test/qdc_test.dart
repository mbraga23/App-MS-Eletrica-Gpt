import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/main.dart';
import 'package:eletro_dimensiona/qdc/models.dart';
import 'package:eletro_dimensiona/qdc/editor.dart';
import 'package:eletro_dimensiona/qdc/painter.dart';

void main() {
  test(
    'terminal routes follow a move, removal and undo restore the drawing',
    () {
      final d = QdcDesign()..seed(['Luz', 'Tomadas', 'Chuveiro', 'Ar']);
      addTearDown(d.dispose);
      const from = PortRef('dps-1', 0), to = PortRef('idr', 1);
      final n = d.wires.length;
      expect(d.connect(from, to, wireBlue), isTrue);
      expect(d.connect(to, from, wireBlue), isFalse);
      expect(d.wires.length, n + 1);
      final before = d.port(from)!;
      final deviceBefore = d.device('dps-1')!;
      d.beginMove();
      d.move('dps-1', deviceBefore.position + const Offset(10, 60));
      d.endMove('dps-1', snap: false);
      expect(wirePoints(d, d.wires.last).first, before + const Offset(10, 60));
      d.seed(['Changed']); // Parent refreshes must never erase user work.
      expect(
        d.device('dps-1')!.position,
        deviceBefore.position + const Offset(10, 60),
      );
      d.removeDevice('dps-1');
      expect(
        d.wires.any(
          (w) => w.from.deviceId == 'dps-1' || w.to.deviceId == 'dps-1',
        ),
        isFalse,
      );
      d.undo();
      expect(d.port(from), before + const Offset(10, 60));
      expect(d.wires.length, n + 1);
      d.undo();
      expect(d.port(from), before);
    },
  );

  test(
    'all illustrated terminal references are valid; catalogue preserves widths and prices',
    () {
      final d = QdcDesign()..seed(List.generate(13, (i) => 'Circuit $i'));
      addTearDown(d.dispose);
      for (final w in d.wires) {
        expect(d.port(w.from), isNotNull);
        expect(d.port(w.to), isNotNull);
      }
      // Presentation routes must not join load outputs back to the input
      // or connect the downstream neutral bar directly to the supply.
      expect(
        d.wires.any(
          (w) =>
              w.from.deviceId == 'supply-1' &&
                  (w.to.deviceId.startsWith('circuit-') ||
                      w.to.deviceId == 'neutral') ||
              w.to.deviceId == 'supply-1' &&
                  (w.from.deviceId.startsWith('circuit-') ||
                      w.from.deviceId == 'neutral'),
        ),
        isFalse,
      );
      final p = qdcCatalog.firstWhere((p) => p.id == 'idr-2p');
      final id = d.add(p);
      expect(d.device(id)!.size.width, moduleWidth * 2);
      expect(d.device(id)!.partId, p.id);
      expect(
        d.device('circuit-12')!.position.dy,
        greaterThan(d.device('circuit-0')!.position.dy),
      );
      expect(
        d.connect(const PortRef('idr', 99), const PortRef('dps-1', 0), wireRed),
        isFalse,
      );
    },
  );

  testWidgets(
    'move and connect with mobile scaling, retain scene after editor rebuild',
    (tester) async {
      tester.view.reset();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final d = QdcDesign()..seed(['Luz', 'Tomadas', 'Chuveiro', 'Ar']);
      addTearDown(d.dispose);
      Future<void> show() => tester.pumpWidget(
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
      await show();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      Offset screen(Offset point) =>
          (tester.renderObject(find.byKey(const ValueKey('qdc-artwork')))
                  as RenderBox)
              .localToGlobal(point);
      final initial = d.device('dps-1')!.position;

      await tester.dragFrom(
        screen(initial + const Offset(20, 90)),
        const Offset(14, 38),
      );
      await tester.pumpAndSettle();
      expect(d.device('dps-1')!.position, isNot(initial));
      await tester.tap(find.text('Fios'));
      await tester.pumpAndSettle();
      final count = d.wires.length;
      await tester.tapAt(screen(d.port(const PortRef('dps-1', 0))!));
      await tester.pump();
      await tester.tapAt(screen(d.port(const PortRef('idr', 1))!));
      await tester.pumpAndSettle();
      expect(d.wires.length, count + 1);
      // Gesture drag also ends at a terminal in scene coordinates.
      final a = screen(d.port(const PortRef('dps-2', 0))!);
      final b = screen(d.port(const PortRef('idr', 2))!);
      await tester.dragFrom(a, b - a);
      await tester.pumpAndSettle();
      expect(d.wires.length, count + 2);
      final position = d.device('dps-1')!.position;
      await tester.pumpWidget(const SizedBox());
      await show();
      await tester.pumpAndSettle();
      expect(d.device('dps-1')!.position, position);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('render actual artwork and mobile editor for visual review', (
    tester,
  ) async {
    if (!const bool.fromEnvironment('QDC_PREVIEW')) return;
    await tester.runAsync(() async {
      final fontPath = File('C:/Windows/Fonts/arial.ttf');
      if (await fontPath.exists()) {
        final loader = FontLoader(
          'Roboto',
        )..addFont(fontPath.readAsBytes().then((v) => ByteData.sublistView(v)));
        await loader.load();
      }
      final icons = File(
        'build/unit_test_assets/fonts/MaterialIcons-Regular.otf',
      );
      if (await icons.exists()) {
        await (FontLoader('MaterialIcons')..addFont(
              icons.readAsBytes().then((v) => ByteData.sublistView(v)),
            ))
            .load();
      }
    });
    final d = QdcDesign()..seed(['Luz', 'Tomadas', 'Chuveiro', 'Ar']);
    addTearDown(d.dispose);
    await tester.runAsync(() async {
      await Directory('output/qdc').create(recursive: true);
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(2);
      QdcScenePainter(
        design: d,
        presentation: true,
      ).paint(canvas, Size(designWidth, d.height));
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        (designWidth * 2).round(),
        (d.height * 2).round(),
      );
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        'output/qdc/qdc-preview.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      picture.dispose();
    });
    await tester.binding.setSurfaceSize(const Size(430, 1180));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final boundary = GlobalKey();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          useMaterial3: true,
          fontFamily: 'Roboto',
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1769E0)),
        ),
        home: RepaintBoundary(
          key: boundary,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: QdcEditor(
                design: d,
                catalog: qdcCatalog,
                onAddBudget: (_) {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final image =
          await (boundary.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        'output/qdc/qdc-mobile.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
    await tester.pumpWidget(const SizedBox());
  });
}
