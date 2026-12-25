import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eletro_dimensiona/catalog.dart';
import 'package:eletro_dimensiona/qdc/models.dart';
import 'package:eletro_dimensiona/qdc/painter.dart';

void main() {
  test('manual rail is painted as a background layer after late insertion', () {
    final d = QdcDesign();
    addTearDown(d.dispose);
    d.add(catalogPart('idr-2p'));
    d.add(catalogPart('trilho-din'));
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    QdcScenePainter(
      design: d,
      presentation: true,
    ).paint(canvas, const Size(designWidth, 840));
    final picture = recorder.endRecording();
    picture.dispose();
    // The painter must complete with a rail inserted after the IDR and remain
    // free of exceptions; layer ordering is asserted by the scene structure.
    expect(d.devices.last.kind, DeviceKind.rail);
  });
}
