import 'package:flutter/material.dart';
import '../qdc/models.dart';
import '../qdc/painter.dart';
import 'content.dart';

/// Original vector illustrations. Reuses the QDC component artwork, not
/// manufacturer wiring diagrams. Every scene highlights a hypothesis.
class CaseIllustration extends CustomPainter {
  const CaseIllustration(this.topic);
  final HomeCase topic;
  static const width = 620.0, height = 360.0;
  void _text(
    Canvas c,
    String value,
    Offset at, {
    double size = 12,
    Color color = Colors.white,
    double max = 500,
    int lines = 1,
  }) => DeviceArtwork.text(
    c,
    value,
    at,
    size,
    color,
    width: max,
    lines: lines,
    weight: FontWeight.w700,
  );
  void _wire(
    Canvas c,
    List<Offset> points,
    Color color, {
    double thickness = 6,
  }) {
    final p = roundedWire(points);
    c.drawPath(
      p,
      Paint()
        ..color = const Color(0x6608172D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness + 3
        ..strokeCap = StrokeCap.round,
    );
    c.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = thickness
        ..strokeCap = StrokeCap.round,
    );
  }

  void _part(
    Canvas c,
    DeviceKind kind,
    Offset pos, {
    int poles = 1,
    double scale = .85,
    String rating = 'DJ',
  }) {
    c.save();
    c.translate(pos.dx, pos.dy);
    c.scale(scale);
    DeviceArtwork.paint(
      c,
      QdcDevice(
        id: 'illustration',
        kind: kind,
        position: Offset.zero,
        label: '',
        poles: poles,
        rating: rating,
      ),
    );
    c.restore();
  }

  void _socket(Canvas c, Offset at, {double scale = 1}) {
    c.save();
    c.translate(at.dx, at.dy);
    c.scale(scale);
    final r = RRect.fromRectAndRadius(
      const Rect.fromLTWH(0, 0, 90, 106),
      const Radius.circular(12),
    );
    c.drawRRect(
      r.shift(const Offset(3, 5)),
      Paint()..color = const Color(0x55122233),
    );
    DeviceArtwork.gradient(c, const Rect.fromLTWH(0, 0, 90, 106), const [
      Color(0xFFCED3D4),
      Color(0xFFFFFFFF),
      Color(0xFFD7DEDF),
    ], radius: 12);
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(12, 18, 66, 69),
        const Radius.circular(10),
      ),
      Paint()..color = const Color(0xFFECF0EE),
    );
    for (final p in [
      const Offset(31, 57),
      const Offset(59, 57),
      const Offset(45, 39),
    ]) {
      c.drawCircle(p, 5, Paint()..color = const Color(0xFF2E3B40));
      c.drawCircle(
        p + const Offset(-1, -1),
        2,
        Paint()..color = const Color(0xFF63737A),
      );
    }
    DeviceArtwork.screw(c, const Offset(45, 10), radius: 3);
    DeviceArtwork.screw(c, const Offset(45, 96), radius: 3);
    c.restore();
  }

  void _appliance(Canvas c, Offset at, GuideScene scene) {
    c.save();
    c.translate(at.dx, at.dy);
    if (scene == GuideScene.shower) {
      DeviceArtwork.gradient(c, const Rect.fromLTWH(0, 10, 115, 42), const [
        Color(0xFFBFCAD0),
        Color(0xFFFFFFFF),
        Color(0xFFDAE4EA),
      ], radius: 17);
      c.drawOval(
        const Rect.fromLTWH(13, 42, 94, 20),
        Paint()..color = const Color(0xFF889FAE),
      );
      for (var i = 0; i < 5; i++) {
        DeviceArtwork.line(
          c,
          Offset(25 + i * 15, 75),
          Offset(21 + i * 17, 130),
          const Color(0xFF71C2FF),
          3,
        );
      }
    } else if (scene == GuideScene.motor) {
      DeviceArtwork.gradient(c, const Rect.fromLTWH(-22, 5, 165, 83), const [
        Color(0xFFDFE7EA),
        Color(0xFFFFFFFF),
        Color(0xFFCED8DB),
      ], radius: 10);
      for (var i = 0; i < 5; i++) {
        DeviceArtwork.line(
          c,
          Offset(-10, 45 + i * 7),
          Offset(130, 45 + i * 7),
          const Color(0xFF798C98),
          2,
        );
      }
      c.drawCircle(const Offset(126, 26), 4, Paint()..color = wireGreen);
      _text(c, 'AR / MOTOR', const Offset(13, 105), size: 12, max: 140);
    } else {
      DeviceArtwork.gradient(c, const Rect.fromLTWH(0, 0, 110, 148), const [
        Color(0xFFBCC7CF),
        Color(0xFFF9FBFA),
        Color(0xFFD4DEE3),
      ], radius: 9);
      c.drawCircle(
        const Offset(55, 83),
        36,
        Paint()..color = const Color(0xFF8A9CA9),
      );
      c.drawCircle(
        const Offset(55, 83),
        27,
        Paint()..color = const Color(0xFF2B5A80),
      );
      c.drawCircle(
        const Offset(48, 74),
        18,
        Paint()..color = const Color(0xFF608AAB),
      );
      DeviceArtwork.line(
        c,
        const Offset(12, 32),
        const Offset(98, 32),
        const Color(0xFF91A3AE),
      );
      c.drawCircle(
        const Offset(84, 18),
        7,
        Paint()..color = const Color(0xFF8298A4),
      );
    }
    c.restore();
  }

  void _lamp(Canvas c, Offset at, {bool dim = false}) {
    c.save();
    c.translate(at.dx, at.dy);
    c.drawCircle(
      const Offset(46, 45),
      62,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFFFE887).withValues(alpha: dim ? .18 : .65),
            Colors.transparent,
          ],
        ).createShader(const Rect.fromLTWH(-16, -17, 124, 124)),
    );
    c.drawOval(
      const Rect.fromLTWH(15, 9, 63, 78),
      Paint()..color = dim ? const Color(0xFFB7C9D0) : const Color(0xFFFFECA9),
    );
    DeviceArtwork.gradient(c, const Rect.fromLTWH(28, 70, 38, 28), const [
      Color(0xFF6C818D),
      Color(0xFFD7E0E4),
      Color(0xFF7D8C94),
    ], radius: 3);
    for (var i = 0; i < 3; i++) {
      DeviceArtwork.line(
        c,
        Offset(28, 77 + i * 7),
        Offset(66, 73 + i * 7),
        const Color(0xFF627D8C),
      );
    }
    c.restore();
  }

  void _focus(Canvas c, Offset point, String text) {
    c.drawCircle(point, 26, Paint()..color = const Color(0x55FF6D39));
    c.drawCircle(
      point,
      18,
      Paint()
        ..color = const Color(0xFFFFDC59)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    _text(
      c,
      '!',
      point - const Offset(3, 10),
      size: 20,
      color: const Color(0xFFFFF5BD),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(218, 53, 378, 29),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF122D50),
    );
    _text(
      c,
      text,
      const Offset(229, 60),
      size: 13,
      color: const Color(0xFFFFDD66),
      max: 355,
    );
  }

  @override
  void paint(Canvas c, Size size) {
    c.save();
    c.scale(size.width / width, size.height / height);
    const bounds = Rect.fromLTWH(0, 0, width, height);
    c.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF3264A5), Color(0xFF17365D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(bounds),
    );
    for (double x = 0; x <= width; x += 12) {
      DeviceArtwork.line(
        c,
        Offset(x, 0),
        Offset(x, height),
        Colors.white.withValues(alpha: x % 60 == 0 ? .1 : .04),
        .7,
      );
    }
    for (double y = 0; y <= height; y += 12) {
      DeviceArtwork.line(
        c,
        Offset(0, y),
        Offset(width, y),
        Colors.white.withValues(alpha: y % 60 == 0 ? .1 : .04),
        .7,
      );
    }
    _text(c, 'ELETRODIMENSIONA', const Offset(24, 20), size: 12);
    _text(
      c,
      'CASO ${topic.id.toString().padLeft(2, '0')}',
      const Offset(504, 20),
      size: 12,
      max: 100,
    );
    final s = topic.scene;
    var point = const Offset(323, 280);
    if ([
      GuideScene.neutralEarth,
      GuideScene.crossedNeutral,
      GuideScene.missingEarth,
      GuideScene.looseNeutral,
    ].contains(s)) {
      _part(
        c,
        DeviceKind.idr,
        const Offset(50, 110),
        poles: 2,
        rating: 'IDR',
        scale: .8,
      );
      _part(c, DeviceKind.neutralBar, const Offset(277, 120), scale: 1);
      _part(c, DeviceKind.earthBar, const Offset(411, 120), scale: 1);
      _text(c, 'N', const Offset(281, 97), size: 15);
      _text(c, 'PE', const Offset(408, 97), size: 15);
      _wire(c, const [
        Offset(78, 262),
        Offset(78, 299),
        Offset(288, 299),
        Offset(288, 200),
      ], wireBlue);
      _wire(c, const [
        Offset(422, 244),
        Offset(500, 244),
        Offset(500, 286),
      ], wireGreen);
      if (s == GuideScene.neutralEarth) {
        _wire(c, const [
          Offset(288, 172),
          Offset(354, 172),
          Offset(354, 218),
          Offset(422, 218),
        ], wireBlue);
        point = const Offset(354, 193);
      } else if (s == GuideScene.crossedNeutral) {
        _part(
          c,
          DeviceKind.idr,
          const Offset(502, 112),
          poles: 2,
          scale: .7,
          rating: 'IDR',
        );
        _wire(c, const [
          Offset(516, 245),
          Offset(516, 312),
          Offset(288, 312),
          Offset(288, 247),
        ], wireBlue);
        point = const Offset(375, 312);
      } else {
        point = s == GuideScene.missingEarth
            ? const Offset(470, 244)
            : const Offset(200, 299);
        c.drawRect(
          Rect.fromCenter(center: point, width: 34, height: 20),
          Paint()..color = const Color(0xFF214A7B),
        );
      }
    } else if (s == GuideScene.surge) {
      // Detail view only: never draw a DPS in series with a load.
      DeviceArtwork.rail(c, const Rect.fromLTWH(44, 187, 183, 21));
      _part(c, DeviceKind.dps, const Offset(81, 90), scale: 1.2, rating: 'DPS');
      c.drawRect(
        const Rect.fromLTWH(94, 250, 30, 10),
        Paint()..color = Colors.red,
      );
      point = const Offset(108, 259);
      _text(c, 'DETALHE DO MÓDULO', const Offset(274, 128), size: 17, max: 300);
      _text(
        c,
        'O indicador depende do modelo.\nConferir o manual do fabricante.\n\nFalha sinalizada exige avaliação\ne substituição quando indicada.',
        const Offset(274, 168),
        size: 14,
        max: 290,
        lines: 6,
      );
    } else if (s == GuideScene.unlabelled) {
      DeviceArtwork.rail(c, const Rect.fromLTWH(90, 184, 440, 23));
      for (var i = 0; i < 6; i++) {
        _part(
          c,
          DeviceKind.breaker,
          Offset(115 + i * 62, 100),
          rating: '?',
          scale: .95,
        );
        _text(c, '?', Offset(127 + i * 62, 282), size: 18);
      }
      point = const Offset(310, 292);
    } else {
      final dr = [
        GuideScene.wetCircuit,
        GuideScene.drTest,
        GuideScene.applianceShock,
      ].contains(s);
      final left = dr ? DeviceKind.idr : DeviceKind.breaker;
      _wire(c, const [
        Offset(74, 242),
        Offset(74, 285),
        Offset(435, 285),
        Offset(435, 163),
      ], wireRed);
      _wire(c, const [
        Offset(148, 125),
        Offset(148, 307),
        Offset(495, 307),
        Offset(495, 220),
      ], wireBlue);
      DeviceArtwork.rail(c, const Rect.fromLTWH(44, 172, 145, 18));
      _part(
        c,
        left,
        const Offset(58, 97),
        poles: dr ? 2 : 1,
        rating: dr ? 'IDR' : 'DJ',
      );
      _text(
        c,
        dr ? 'DR' : 'CIRCUITO',
        const Offset(49, 70),
        size: 13,
        max: 150,
      );
      if ([
        GuideScene.shower,
        GuideScene.motor,
        GuideScene.applianceShock,
      ].contains(s)) {
        _appliance(c, const Offset(429, 108), s);
      } else if ([
        GuideScene.ledGlow,
        GuideScene.switchedNeutral,
        GuideScene.voltageDrop,
      ].contains(s)) {
        _lamp(
          c,
          const Offset(427, 119),
          dim: s == GuideScene.ledGlow || s == GuideScene.switchedNeutral,
        );
        if (s == GuideScene.switchedNeutral) {
          c.drawRRect(
            RRect.fromRectAndRadius(
              const Rect.fromLTWH(267, 283, 36, 38),
              const Radius.circular(4),
            ),
            Paint()..color = const Color(0xFFE1E9EB),
          );
          DeviceArtwork.line(
            c,
            const Offset(280, 290),
            const Offset(291, 315),
            const Color(0xFF6B7C89),
            4,
          );
        }
      } else if (s == GuideScene.adapters) {
        _socket(c, const Offset(450, 106));
        DeviceArtwork.gradient(
          c,
          const Rect.fromLTWH(347, 178, 195, 67),
          const [Color(0xFFE8E2D1), Color(0xFFF9F8F4), Color(0xFFB7B4AA)],
          radius: 8,
        );
        for (var i = 0; i < 3; i++) {
          _socket(c, Offset(363 + i * 53, 185), scale: .45);
        }
        _socket(c, const Offset(345, 229), scale: .63);
        point = const Offset(387, 245);
      } else if (s == GuideScene.overload) {
        for (var i = 0; i < 3; i++) {
          _socket(c, Offset(339 + i * 79, 130), scale: .76);
          _wire(
            c,
            [
              const Offset(435, 285),
              Offset(367 + i * 79, 285),
              Offset(367 + i * 79, 212),
            ],
            wireRed,
            thickness: 4,
          );
        }
      } else if (s == GuideScene.extension) {
        for (var i = 0; i < 4; i++) {
          c.drawOval(
            Rect.fromLTWH(303 + i * 12, 131, 115, 120),
            Paint()
              ..color = i.isEven ? wireRed : const Color(0xFF182835)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 8,
          );
        }
        _socket(c, const Offset(477, 151), scale: .68);
      } else {
        _socket(c, const Offset(426, 118));
      }

      if ([
        GuideScene.shortCircuit,
        GuideScene.splice,
        GuideScene.damagedCable,
      ].contains(s)) {
        point = const Offset(288, 285);
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(263, 271, 52, 27),
            const Radius.circular(3),
          ),
          Paint()..color = const Color(0xFF15273A),
        );
        for (var i = 0; i < 5; i++) {
          DeviceArtwork.line(
            c,
            Offset(264, 277 + i * 3),
            Offset(312, 281 + i * 3),
            const Color(0xFFF1AA54),
            1.8,
          );
        }
        if (s == GuideScene.shortCircuit) {
          _wire(c, const [Offset(288, 285), Offset(288, 307)], wireRed);
        }
      } else if (s == GuideScene.oversized) {
        point = const Offset(76, 151);
        _text(
          c,
          'CORRENTE NOMINAL\nVERSUS CAPACIDADE DO CABO',
          const Offset(194, 110),
          size: 11,
          max: 207,
          lines: 2,
        );
      } else if (s == GuideScene.hotTerminal) {
        point = const Offset(76, 238);
      } else if (s == GuideScene.hotSocket) {
        c.drawOval(
          const Rect.fromLTWH(443, 151, 66, 56),
          Paint()..color = const Color(0x8853432C),
        );
        point = const Offset(472, 174);
      } else if (s == GuideScene.wrongVoltage) {
        _text(
          c,
          'ETIQUETA DO APARELHO\n≠ TENSÃO DO PONTO',
          const Offset(208, 127),
          size: 12,
          max: 195,
          lines: 2,
        );
        point = const Offset(472, 174);
      } else if (s == GuideScene.deadSocket) {
        point = const Offset(344, 285);
        c.drawRect(
          const Rect.fromLTWH(328, 278, 32, 14),
          Paint()..color = const Color(0xFF214A7B),
        );
      } else if (s == GuideScene.drTest) {
        point = const Offset(75, 165);
      } else if (s == GuideScene.wetCircuit) {
        point = const Offset(472, 183);
        for (var i = 0; i < 4; i++) {
          c.drawOval(
            Rect.fromLTWH(386 + i * 39, 91 + (i % 2) * 12, 9, 18),
            Paint()..color = const Color(0xFF69C8FF),
          );
        }
      } else if (s == GuideScene.ledGlow) {
        point = const Offset(472, 162);
      } else if (s == GuideScene.applianceShock) {
        point = const Offset(528, 203);
      } else if (s == GuideScene.shower) {
        point = const Offset(425, 133);
      } else if (s == GuideScene.motor) {
        point = const Offset(415, 168);
      } else if (s == GuideScene.extension) {
        point = const Offset(377, 202);
      } else if (s == GuideScene.overload) {
        point = const Offset(438, 262);
      } else if (s == GuideScene.switchedNeutral) {
        point = const Offset(285, 302);
      }
    }
    _focus(c, point, topic.focus);
    _text(
      c,
      'HIPÓTESE ILUSTRADA · NÃO É ESQUEMA DE EXECUÇÃO',
      const Offset(24, 337),
      size: 11,
      color: const Color(0xFFBED5EF),
      max: 575,
    );
    c.restore();
  }

  @override
  bool shouldRepaint(covariant CaseIllustration oldDelegate) =>
      topic.id != oldDelegate.topic.id;
}
