import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'models.dart';

/// Both thumbnails and the editor use the same artwork and terminal coordinates.
class DeviceArtwork {
  static void text(
    Canvas c,
    String value,
    Offset p,
    double fontSize,
    Color color, {
    FontWeight weight = FontWeight.w500,
    double width = 200,
    int lines = 1,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontFamily: 'Roboto',
          fontSize: fontSize,
          fontWeight: weight,
          color: color,
          height: 1.08,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: lines,
      ellipsis: '…',
    )..layout(maxWidth: width);
    tp.paint(c, p);
  }

  static void line(Canvas c, Offset a, Offset b, Color color, [double w = 1]) {
    c.drawLine(
      a,
      b,
      Paint()
        ..color = color
        ..strokeWidth = w
        ..strokeCap = StrokeCap.round,
    );
  }

  static void gradient(
    Canvas c,
    Rect r,
    List<Color> colors, {
    double radius = 0,
    bool vertical = false,
  }) {
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      Paint()
        ..shader = LinearGradient(
          begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: colors,
        ).createShader(r),
    );
  }

  static void screw(
    Canvas c,
    Offset p, {
    bool dark = false,
    double radius = 8,
  }) {
    c.drawCircle(
      p + const Offset(.6, 1),
      radius + 1.8,
      Paint()..color = const Color(0xFF898E88),
    );
    c.drawCircle(p, radius + 1.2, Paint()..color = const Color(0xFFF3F2E5));
    final bounds = Rect.fromCircle(center: p, radius: radius);
    c.drawCircle(
      p,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.4, -.5),
          colors: dark
              ? [
                  const Color(0xFF737366),
                  const Color(0xFF42463A),
                  const Color(0xFF141714),
                ]
              : [
                  const Color(0xFFFFFFF5),
                  const Color(0xFFBDC2AC),
                  const Color(0xFF626A57),
                ],
          stops: const [0, .52, 1],
        ).createShader(bounds),
    );
    c.save();
    c.translate(p.dx, p.dy);
    c.rotate(-.38);
    line(
      c,
      Offset(-radius * .67, 0),
      Offset(radius * .67, 0),
      const Color(0xFF35382D),
      2,
    );
    line(
      c,
      Offset(0, -radius * .65),
      Offset(0, radius * .65),
      const Color(0xFF35382D),
      1.8,
    );
    line(
      c,
      Offset(-radius * .62, 1),
      Offset(radius * .62, 1),
      const Color(0xFFAEB49C),
      .6,
    );
    c.restore();
  }

  static void paint(Canvas c, QdcDevice d) {
    c.save();
    c.translate(d.position.dx, d.position.dy);
    if (d.modular) {
      final r = Offset.zero & d.size;
      c.drawShadow(
        Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(3))),
        Colors.black,
        4,
        false,
      );
      switch (d.kind) {
        case DeviceKind.breaker:
          _breaker(c, d);
        case DeviceKind.dps:
          _dps(c, d);
        case DeviceKind.idr:
          _idr(c, d);
        default:
          break;
      }
    } else {
      switch (d.kind) {
        case DeviceKind.phaseBar:
          _phaseBar(c, d);
        case DeviceKind.earthBar || DeviceKind.neutralBar:
          _sideBar(c, d);
        case DeviceKind.terminal:
          _terminal(c, d);
        case DeviceKind.rail:
          rail(c, Offset.zero & d.size);
        default:
          break;
      }
    }
    c.restore();
  }

  static void _housing(Canvas c, Rect r) {
    gradient(c, r, const [
      Color(0xFFC4C9C8),
      Color(0xFFF9FAF6),
      Color(0xFFFFFFFF),
      Color(0xFFD9DCDA),
    ], radius: 2);
    line(
      c,
      r.topLeft + const Offset(1, 2),
      r.topRight - const Offset(1, -2),
      Colors.white,
      1.5,
    );
    gradient(c, Rect.fromLTWH(r.left + 2, 32, r.width - 4, 118), const [
      Color(0xFFD8DCD7),
      Color(0xFFFDFDF9),
      Color(0xFFEDEFEA),
    ], radius: 2);
    for (final y in [29.0, 34.0, 148.0, 153.0]) {
      line(
        c,
        Offset(r.left + 2, y),
        Offset(r.right - 2, y),
        const Color(0xFFB5BCB6),
        .7,
      );
    }
    for (final y in [3.0, 155.0]) {
      for (var i = 0; i < 3; i++) {
        line(
          c,
          Offset(r.left + 3, y + i * 4),
          Offset(r.left + 6, y + i * 4),
          const Color(0xFFCAD0C9),
          1,
        );
        line(
          c,
          Offset(r.right - 6, y + i * 4),
          Offset(r.right - 3, y + i * 4),
          const Color(0xFFCAD0C9),
          1,
        );
      }
    }
  }

  static void _breaker(Canvas c, QdcDevice d) {
    for (var i = 0; i < d.poles; i++) {
      final x = i * moduleWidth;
      _housing(c, Rect.fromLTWH(x, 0, moduleWidth, deviceHeight));
      screw(c, Offset(x + 21, 16));
      screw(c, Offset(x + 21, 166));
      text(
        c,
        'ELECTRO',
        Offset(x + 4, 45),
        7.2,
        const Color(0xFFBA2019),
        weight: FontWeight.w900,
        width: 36,
      );
      text(
        c,
        d.rating.isEmpty ? 'DJ' : d.rating,
        Offset(x + 4, 57),
        8,
        const Color(0xFF323A35),
        weight: FontWeight.w700,
        width: 36,
      );
      text(
        c,
        'DISJUNTOR',
        Offset(x + 4, 69),
        3.8,
        const Color(0xFF454D47),
        width: 35,
      );
      text(
        c,
        'DIN • ${d.poles}P',
        Offset(x + 4, 76),
        4.5,
        const Color(0xFF454D47),
        width: 34,
      );
      // Small printed contact symbol, characteristic of the reference's front labels.
      final symbol = Path()
        ..moveTo(x + 32, 64)
        ..lineTo(x + 32, 70)
        ..moveTo(x + 32, 76)
        ..lineTo(x + 32, 83)
        ..moveTo(x + 32, 76)
        ..lineTo(x + 28, 71);
      c.drawPath(
        symbol,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0xFF4C534D)
          ..strokeWidth = .75,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x + 6, 100, 30, 42),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFF77180F),
      );
      gradient(
        c,
        Rect.fromLTWH(x + 7, 100, 28, 36),
        const [Color(0xFFFF6755), Color(0xFFEC3021), Color(0xFFAF160D)],
        vertical: true,
        radius: 3,
      );
      gradient(
        c,
        Rect.fromLTWH(x + 7, 127, 28, 13),
        const [Color(0xFFFE5240), Color(0xFFD02213), Color(0xFF8C130E)],
        vertical: true,
        radius: 2,
      );
      line(
        c,
        Offset(x + 10, 102),
        Offset(x + 32, 102),
        const Color(0xFFFFA79A),
        .8,
      );
      text(
        c,
        'O · OFF',
        Offset(x + 10, 105),
        5,
        Colors.white,
        weight: FontWeight.w700,
        width: 25,
      );
      for (var rib = 0; rib < 3; rib++) {
        line(
          c,
          Offset(x + 9, 129 + rib * 3.0),
          Offset(x + 33, 129 + rib * 3.0),
          const Color(0xFFBD2014),
          .8,
        );
      }
      text(c, '${i * 2 + 1}', Offset(x + 32, 22), 4.6, const Color(0xFF70776F));
      text(
        c,
        '${i * 2 + 2}',
        Offset(x + 32, 173),
        4.6,
        const Color(0xFF70776F),
      );
    }
    if (d.poles > 1) {
      gradient(
        c,
        Rect.fromLTWH(8, 133, d.size.width - 16, 8),
        const [Color(0xFFFF4D38), Color(0xFFBC180F)],
        vertical: true,
        radius: 2,
      );
    }
  }

  static void _dps(Canvas c, QdcDevice d) {
    final w = d.size.width;
    gradient(c, Rect.fromLTWH(0, 0, w, deviceHeight), const [
      Color(0xFF8A0C0C),
      Color(0xFFF33832),
      Color(0xFFD51C18),
      Color(0xFF8F1010),
    ], radius: 2);
    gradient(c, Rect.fromLTWH(3, 37, w - 6, 107), const [
      Color(0xFFFF4F46),
      Color(0xFFE42420),
      Color(0xFFB71412),
    ], radius: 2);
    for (final y in [16.0, 166.0]) {
      c.drawCircle(
        Offset(21, y),
        9.5,
        Paint()..color = const Color(0xFF6A0808),
      );
      screw(c, Offset(21, y), radius: 7.4, dark: true);
    }
    c.drawRect(
      Rect.fromLTWH(6, 52, w - 12, 74),
      Paint()..color = const Color(0xFFFFFEF4),
    );
    text(
      c,
      'DPS',
      const Offset(10, 56),
      12,
      const Color(0xFFB11516),
      weight: FontWeight.w900,
      width: w - 15,
    );
    text(c, 'CLASSE II', const Offset(9, 73), 4.6, const Color(0xFF315C88));
    text(
      c,
      d.rating,
      const Offset(9, 82),
      7,
      const Color(0xFF315C88),
      weight: FontWeight.w800,
      width: w - 14,
    );
    text(c, 'PROTEÇÃO', const Offset(9, 95), 3.8, const Color(0xFF315C88));
    text(
      c,
      'CONTRA SURTOS',
      const Offset(9, 101),
      3.2,
      const Color(0xFF315C88),
    );
    for (var i = 0; i < 4; i++) {
      line(
        c,
        Offset(9, 110 + i * 3.0),
        Offset(w - 9, 110 + i * 3.0),
        const Color(0xFF84ADCD),
        .7,
      );
    }
    c.drawRect(
      Rect.fromLTWH(7, 132, w - 14, 9),
      Paint()..color = const Color(0xFF3D4E29),
    );
    gradient(c, Rect.fromLTWH(9, 133, w - 18, 6), const [
      Color(0xFF85C944),
      Color(0xFF477624),
    ], radius: 1);
    line(c, const Offset(3, 36), Offset(w - 3, 36), const Color(0xFF861416));
    line(c, const Offset(3, 147), Offset(w - 3, 147), const Color(0xFF861416));
  }

  static void _idr(Canvas c, QdcDevice d) {
    final w = d.size.width;
    _housing(c, Rect.fromLTWH(0, 0, w, deviceHeight));
    gradient(c, Rect.fromLTWH(4, 40, w - 8, 105), const [
      Color(0xFFCACDC7),
      Color(0xFFF6F7F2),
      Color(0xFFE6E8E2),
    ], radius: 2);
    for (var i = 0; i < d.poles; i++) {
      screw(c, Offset((i + .5) * moduleWidth, 16), radius: 7.5);
      screw(c, Offset((i + .5) * moduleWidth, 166), radius: 7.5);
    }
    line(c, const Offset(5, 53), Offset(w - 5, 53), const Color(0xFF22813A), 3);
    text(
      c,
      'EletroDimensiona',
      const Offset(42, 59),
      7.8,
      const Color(0xFF27813B),
      weight: FontWeight.w700,
      width: w - 47,
    );
    text(
      c,
      'IDR  •  ${d.poles}P',
      const Offset(42, 72),
      6.5,
      const Color(0xFF536052),
      width: w - 46,
    );
    text(
      c,
      d.rating,
      const Offset(42, 85),
      10,
      const Color(0xFF3E453D),
      weight: FontWeight.w700,
      width: w - 46,
    );
    text(
      c,
      '30 mA',
      const Offset(42, 130),
      7.8,
      const Color(0xFF515A50),
      width: w - 48,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(9, 69, 23, 17),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFFACB1A9),
    );
    gradient(
      c,
      const Rect.fromLTWH(10, 69, 21, 14),
      const [Color(0xFFFFFFFF), Color(0xFFCDD2C9)],
      vertical: true,
      radius: 2,
    );
    text(c, 'T', const Offset(18, 72), 6, const Color(0xFF52604D));
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(8, 97, 28, 41),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF696F68),
    );
    gradient(
      c,
      const Rect.fromLTWH(9, 98, 25, 38),
      const [Color(0xFFD8DBD3), Color(0xFFB7BDB2), Color(0xFF727B6E)],
      vertical: true,
      radius: 6,
    );
    line(
      c,
      const Offset(13, 102),
      const Offset(28, 102),
      const Color(0xFFF7F7EE),
      2,
    );
    line(
      c,
      const Offset(12, 126),
      const Offset(29, 126),
      const Color(0xFF858D80),
      1,
    );
    line(
      c,
      Offset(w - 27, 115),
      Offset(w - 9, 115),
      const Color(0xFF5D6858),
      .7,
    );
    text(c, '~', Offset(w - 23, 104), 9, const Color(0xFF66715E));
  }

  static void _phaseBar(Canvas c, QdcDevice d) {
    for (final p in d.terminals) {
      gradient(c, Rect.fromLTWH(p.dx - 4, 12, 8, 18), const [
        Color(0xFF9D6418),
        Color(0xFFF6D779),
        Color(0xFFBC812A),
      ]);
    }
    gradient(c, Rect.fromLTWH(0, 0, d.size.width, 16), const [
      Color(0xFFD8A40D),
      Color(0xFFFFE73C),
      Color(0xFFBC8808),
    ], radius: 2);
    line(
      c,
      const Offset(4, 3),
      Offset(d.size.width - 5, 3),
      const Color(0xFFFFF39D),
      1,
    );
    for (var i = 0; i < d.terminals.length; i++) {
      final phase = i % d.poles + 1;
      final color = [wireRed, wireBlack, const Color(0xFFB26521)][phase - 1];
      c.drawRect(
        Rect.fromLTWH(d.terminals[i].dx - 8, 5, 16, 9),
        Paint()..color = color,
      );
      text(
        c,
        'L$phase',
        Offset(d.terminals[i].dx - 5, 6),
        6,
        Colors.white,
        weight: FontWeight.w700,
      );
    }
  }

  static void _sideBar(Canvas c, QdcDevice d) {
    final color = d.kind == DeviceKind.neutralBar
        ? const Color(0xFF448AD0)
        : const Color(0xFF58A83C);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(0, 0, 22, 160),
        const Radius.circular(2),
      ),
      Paint()..color = color,
    );
    gradient(c, const Rect.fromLTWH(3, 3, 16, 154), const [
      Color(0xFF976323),
      Color(0xFFEFD890),
      Color(0xFFBA963F),
    ], radius: 2);
    for (final p in d.terminals) {
      screw(c, p, radius: 5.8);
    }
  }

  static void _terminal(Canvas c, QdcDevice d) {
    if (d.partId == 'conector-3') {
      gradient(c, const Rect.fromLTWH(0, 0, 82, 26), const [
        Color(0xFFE5E8E9),
        Color(0xFF99A2A8),
      ], radius: 4);
      for (final port in d.terminals) {
        gradient(c, Rect.fromLTWH(port.dx - 8, 2, 16, 11), const [
          Color(0xFFFFB349),
          Color(0xFFE9670C),
        ], radius: 2);
        c.drawCircle(port, 4, Paint()..color = const Color(0xFF30383D));
      }
      return;
    }
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(7, 9, 68, 17),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF9C7608),
    );
    gradient(c, const Rect.fromLTWH(0, 0, 82, 18), const [
      Color(0xFFE7BF19),
      Color(0xFFFFED51),
      Color(0xFFB28603),
    ], radius: 2);
    line(
      c,
      const Offset(3, 2),
      const Offset(79, 2),
      const Color(0xFFFFF791),
      1,
    );
    for (final port in d.terminals) {
      screw(c, Offset(port.dx, 9), radius: 4);
    }
  }

  static void rail(Canvas c, Rect r) {
    gradient(c, r, const [
      Color(0xFFBEC5C8),
      Color(0xFFFAFCF9),
      Color(0xFF8C999F),
    ], vertical: true);
    line(
      c,
      r.topLeft + const Offset(0, 3),
      r.topRight + const Offset(0, 3),
      Colors.white,
    );
    line(
      c,
      r.bottomLeft - const Offset(0, 3),
      r.bottomRight - const Offset(0, 3),
      const Color(0xFF717D83),
    );
    for (double x = r.left + 14; x < r.right - 10; x += 28) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, r.center.dy - 2, 12, 4),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFF8999A1),
      );
    }
  }
}

/// Filleted orthogonal path: wires have rounded corners, independent of zoom.
Path roundedWire(List<Offset> raw) {
  final points = <Offset>[];
  for (final p in raw) {
    if (points.isEmpty || (points.last - p).distance > .05) points.add(p);
  }
  if (points.length < 2) return Path();
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 1; i < points.length - 1; i++) {
    final before = points[i - 1], at = points[i], after = points[i + 1];
    final radius = math.min(
      16.0,
      math.min((at - before).distance / 2, (after - at).distance / 2),
    );
    final enter = at + (before - at) / (before - at).distance * radius;
    final leave = at + (after - at) / (after - at).distance * radius;
    path.lineTo(enter.dx, enter.dy);
    path.quadraticBezierTo(at.dx, at.dy, leave.dx, leave.dy);
  }
  path.lineTo(points.last.dx, points.last.dy);
  return path;
}

List<Offset> wirePoints(QdcDesign design, WireData wire) {
  final from = design.port(wire.from), to = design.port(wire.to);
  if (from == null || to == null) return [];
  final anchors = [from, ...wire.via, to];
  if (wire.via.isEmpty) {
    final lane = math.min(from.dy, to.dy) - 38;
    return [from, Offset(from.dx, lane), Offset(to.dx, lane), to];
  }
  final result = <Offset>[from];
  for (var i = 1; i < anchors.length; i++) {
    final prev = result.last, next = anchors[i];
    if ((prev.dx - next.dx).abs() > .1 && (prev.dy - next.dy).abs() > .1) {
      result.add(
        i == anchors.length - 1
            ? Offset(next.dx, prev.dy)
            : Offset(prev.dx, next.dy),
      );
    }
    result.add(next);
  }
  return result;
}

class QdcScenePainter extends CustomPainter {
  QdcScenePainter({
    required this.design,
    this.selected,
    this.showPorts = false,
    this.from,
    this.preview,
    this.wireColor = wireRed,
    this.presentation = false,
    this.selectedWire,
    this.draftVia = const [],
  }) : super(repaint: design);
  final QdcDesign design;
  final String? selected;
  final String? selectedWire;
  final List<Offset> draftVia;
  final bool showPorts, presentation;
  final PortRef? from;
  final Offset? preview;
  final Color wireColor;
  @override
  void paint(Canvas c, Size size) {
    final bounds = Offset.zero & size;
    c.drawRect(
      bounds,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.4, -.6),
          radius: 1.5,
          colors: [Color(0xFF376BB4), Color(0xFF204779), Color(0xFF142E56)],
        ).createShader(bounds),
    );
    for (double x = 0; x <= size.width; x += 10) {
      DeviceArtwork.line(
        c,
        Offset(x, 0),
        Offset(x, size.height),
        Colors.white.withValues(alpha: x % 50 == 0 ? .1 : .038),
        .7,
      );
    }
    for (double y = 0; y <= size.height; y += 10) {
      DeviceArtwork.line(
        c,
        Offset(0, y),
        Offset(size.width, y),
        Colors.white.withValues(alpha: y % 50 == 0 ? .1 : .038),
        .7,
      );
    }
    DeviceArtwork.text(
      c,
      'ELETRODIMENSIONA',
      const Offset(28, 22),
      11,
      const Color(0xFFD2E5FF),
      weight: FontWeight.w800,
    );
    DeviceArtwork.text(
      c,
      'QDC / ESTUDO VISUAL',
      const Offset(427, 23),
      8,
      const Color(0xFFADC8EC),
    );
    for (final y in design.backingRailRows) {
      DeviceArtwork.rail(
        c,
        Rect.fromLTWH(railStart - 9, y + 83, railUsableWidth + 18, 24),
      );
    }
    for (final w in design.wires) {
      final path = roundedWire(wirePoints(design, w));
      c.drawPath(
        path,
        Paint()
          ..color = const Color(0x5006172B)
          ..strokeWidth = 10
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      c.drawPath(
        path,
        Paint()
          ..color = w.color
          ..strokeWidth = 7
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
      c.drawPath(
        path,
        Paint()
          ..color = Colors.white.withValues(alpha: .1)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke,
      );
    }
    if (from != null && preview != null && design.port(from!) != null) {
      final draft = WireData(
        id: 'draft',
        from: from!,
        to: PortRef.free(preview!),
        color: wireColor,
        via: draftVia,
      );
      final p = roundedWire(wirePoints(design, draft));
      c.drawPath(
        p,
        Paint()
          ..color = wireColor
          ..strokeWidth = 5
          ..style = PaintingStyle.stroke,
      );
    }
    // A rail is a background mounting surface. Paint manually inserted rails
    // before every modular device, regardless of insertion order.
    final paintingOrder = [
      ...design.devices.where((d) => d.kind == DeviceKind.rail),
      ...design.devices.where((d) => d.kind != DeviceKind.rail),
    ];
    for (final d in paintingOrder) {
      DeviceArtwork.paint(c, d);
      if (d.modular) {
        DeviceArtwork.text(
          c,
          d.label,
          Offset(d.position.dx, d.rect.bottom + 8),
          8,
          const Color(0xFFE4EFFE),
          weight: FontWeight.w700,
          width: d.size.width,
        );
      }
      if (d.kind == DeviceKind.earthBar ||
          d.kind == DeviceKind.neutralBar ||
          d.kind == DeviceKind.terminal) {
        DeviceArtwork.text(
          c,
          d.label,
          d.position - const Offset(0, 18),
          10,
          const Color(0xFFE6F1FF),
          weight: FontWeight.w800,
          width: d.kind == DeviceKind.terminal ? d.size.width : 80,
        );
      }
      if (selected == d.id && !presentation) {
        c.drawRRect(
          RRect.fromRectAndRadius(d.rect.inflate(5), const Radius.circular(5)),
          Paint()
            ..color = const Color(0xFFFFDB45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2,
        );
      }
      if (showPorts && !presentation) {
        for (var i = 0; i < d.terminals.length; i++) {
          c.drawCircle(
            d.position + d.terminals[i],
            12,
            Paint()
              ..color = from == PortRef(d.id, i)
                  ? const Color(0xFFFFFF66)
                  : const Color(0xFF74F0EF)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }
    }
    if (!presentation && selectedWire != null) {
      final w = design.wire(selectedWire!);
      if (w != null) {
        final points = wirePoints(design, w);
        c.drawPath(
          roundedWire(points),
          Paint()
            ..color = const Color(0xFFFFD655)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
        for (var i = 0; i < points.length; i++) {
          c.drawCircle(points[i], 7, Paint()..color = Colors.white);
          c.drawCircle(
            points[i],
            7,
            Paint()
              ..color = const Color(0xFFEDAB13)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2,
          );
        }
      }
    }
    for (final point in draftVia) {
      c.drawCircle(point, 5, Paint()..color = const Color(0xFFFFFF66));
    }
    DeviceArtwork.text(
      c,
      'Apresentação ilustrativa • ligações editáveis',
      Offset(28, size.height - 30),
      9,
      const Color(0xFFB1C9E9),
    );
  }

  @override
  bool shouldRepaint(covariant QdcScenePainter old) => true;
}

class DeviceThumbnailPainter extends CustomPainter {
  const DeviceThumbnailPainter(this.device);
  final QdcDevice device;
  @override
  void paint(Canvas c, Size size) {
    c.save();
    final scale =
        math.min(
          size.width / device.size.width,
          size.height / device.size.height,
        ) *
        .92;
    c.translate(
      (size.width - device.size.width * scale) / 2,
      (size.height - device.size.height * scale) / 2,
    );
    c.scale(scale);
    DeviceArtwork.paint(c, device.moved(Offset.zero));
    c.restore();
  }

  @override
  bool shouldRepaint(covariant DeviceThumbnailPainter old) =>
      old.device != device;
}
