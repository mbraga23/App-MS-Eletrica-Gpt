import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

class QdcPart {
  const QdcPart({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.unit,
    required this.defaultPrice,
    required this.icon,
    required this.color,
  });
  final String id, name, category, description, unit;
  final double defaultPrice;
  final IconData icon;
  final Color color;
}

enum DeviceKind {
  breaker,
  dps,
  idr,
  phaseBar,
  neutralBar,
  earthBar,
  terminal,
  rail,
}

const wireRed = Color(0xFFEF2118);
const wireBlue = Color(0xFF42A5FF);
const wireGreen = Color(0xFF18C447);
const wireBlack = Color(0xFF111B24);
const designWidth = 760.0;
const moduleWidth = 42.0;
const deviceHeight = 182.0;
const railModules = 12;
const railStart = 142.0;
const railUsableWidth = railModules * moduleWidth;

int partPoles(QdcPart part) =>
    int.tryParse(RegExp(r'(\d)p').firstMatch(part.id)?.group(1) ?? '') ?? 1;

DeviceKind? kindForPart(QdcPart part) {
  if (part.id.startsWith('dj-')) return DeviceKind.breaker;
  if (part.id.startsWith('idr-')) return DeviceKind.idr;
  if (part.id.startsWith('dps-')) return DeviceKind.dps;
  if (part.id.startsWith('barramento-fase')) return DeviceKind.phaseBar;
  if (part.id == 'barramento-neutro') return DeviceKind.neutralBar;
  if (part.id == 'barramento' || part.id == 'barramento-terra') {
    return DeviceKind.earthBar;
  }
  if (part.id == 'conector-3' ||
      part.id == 'qdc-entrada' ||
      part.id == 'qdc-saida') {
    return DeviceKind.terminal;
  }
  if (part.id == 'trilho-din') return DeviceKind.rail;
  return null;
}

class QdcDevice {
  const QdcDevice({
    required this.id,
    required this.kind,
    required this.position,
    required this.label,
    this.poles = 1,
    this.rating = '',
    this.partId,
  });
  final String id, label, rating;
  final String? partId;
  final DeviceKind kind;
  final int poles;
  final Offset position;
  Size get size => switch (kind) {
    DeviceKind.breaker ||
    DeviceKind.idr ||
    DeviceKind.dps => Size(poles * moduleWidth, deviceHeight),
    DeviceKind.phaseBar => const Size(railUsableWidth, 30),
    DeviceKind.neutralBar || DeviceKind.earthBar => const Size(22, 160),
    DeviceKind.terminal => const Size(82, 26),
    DeviceKind.rail => const Size(railUsableWidth + 18, 22),
  };
  Rect get rect => position & size;
  bool get modular =>
      kind == DeviceKind.breaker ||
      kind == DeviceKind.dps ||
      kind == DeviceKind.idr;
  List<Offset> get terminals => switch (kind) {
    DeviceKind.breaker || DeviceKind.idr || DeviceKind.dps => [
      for (var p = 0; p < poles; p++) Offset((p + .5) * moduleWidth, 16),
      for (var p = 0; p < poles; p++)
        Offset((p + .5) * moduleWidth, deviceHeight - 16),
    ],
    DeviceKind.neutralBar || DeviceKind.earthBar => [
      for (var p = 0; p < 8; p++) Offset(11, 13 + p * 19),
    ],
    DeviceKind.phaseBar => [
      for (var p = 0; p < railModules; p++) Offset((p + .5) * moduleWidth, 24),
    ],
    DeviceKind.terminal => [
      const Offset(17, 18),
      const Offset(41, 18),
      const Offset(65, 18),
    ],
    DeviceKind.rail => [],
  };
  QdcDevice moved(Offset p) => QdcDevice(
    id: id,
    kind: kind,
    position: p,
    label: label,
    poles: poles,
    rating: rating,
    partId: partId,
  );
}

class PortRef {
  const PortRef(this.deviceId, this.index) : freePosition = null;
  const PortRef.free(Offset point)
    : deviceId = '',
      index = -1,
      freePosition = point;
  final String deviceId;
  final int index;
  final Offset? freePosition;
  bool get isFree => freePosition != null;
  @override
  bool operator ==(Object other) =>
      other is PortRef &&
      deviceId == other.deviceId &&
      index == other.index &&
      freePosition == other.freePosition;
  @override
  int get hashCode => Object.hash(deviceId, index, freePosition);
}

class WireData {
  const WireData({
    required this.id,
    required this.from,
    required this.to,
    required this.color,
    this.via = const [],
    this.lengthMeters = 0,
    this.section = 2.5,
  });
  final String id;
  final PortRef from, to;
  final Color color;
  final List<Offset> via;
  final double lengthMeters, section;
  WireData copyWith({
    PortRef? from,
    PortRef? to,
    Color? color,
    List<Offset>? via,
    double? lengthMeters,
    double? section,
  }) => WireData(
    id: id,
    from: from ?? this.from,
    to: to ?? this.to,
    color: color ?? this.color,
    via: List.unmodifiable(via ?? this.via),
    lengthMeters: lengthMeters ?? this.lengthMeters,
    section: section ?? this.section,
  );
}

class _Snapshot {
  _Snapshot(QdcDesign d)
    : devices = List.of(d.devices),
      wires = List.of(d.wires);
  final List<QdcDevice> devices;
  final List<WireData> wires;
}

/// Parent-owned state survives lazy tab rebuilding.
class QdcDesign extends ChangeNotifier {
  final List<QdcDevice> _devices = [];
  final List<WireData> _wires = [];
  final List<_Snapshot> _history = [];
  _Snapshot? _dragSnapshot;
  int _serial = 0;
  bool initialized = false;
  List<QdcDevice> get devices => List.unmodifiable(_devices);
  List<WireData> get wires => List.unmodifiable(_wires);
  bool get canUndo => _history.isNotEmpty;

  /// Automatic rails belong to circuit rows, not to the current position of a
  /// device. Therefore moving a breaker cannot move its backing rail.
  List<double> get backingRailRows {
    final circuitModules = _devices
        .where((d) => d.kind == DeviceKind.breaker && d.id != 'main')
        .fold<int>(0, (total, d) => total + d.poles);
    final rowCount = (circuitModules + railModules - 1) ~/ railModules;
    return List<double>.generate(rowCount, (row) => 492.0 + row * 260.0);
  }

  List<QdcDevice> get connectableDevices =>
      _devices.where((d) => d.terminals.isNotEmpty).toList();
  double get height => math.max(
    840,
    _devices.fold<double>(0, (v, d) => math.max(v, d.rect.bottom + 160)),
  );
  QdcDevice? device(String id) {
    for (final d in _devices) {
      if (d.id == id) return d;
    }
    return null;
  }

  Offset? port(PortRef ref) {
    if (ref.isFree) return ref.freePosition;
    final d = device(ref.deviceId);
    if (d == null || ref.index < 0 || ref.index >= d.terminals.length) {
      return null;
    }
    return d.position + d.terminals[ref.index];
  }

  PortRef? hitPort(Offset point, {double radius = 16}) {
    PortRef? hit;
    var nearest = radius;
    for (final d in _devices.reversed) {
      for (var i = 0; i < d.terminals.length; i++) {
        final distance = (d.position + d.terminals[i] - point).distance;
        if (distance < nearest) {
          nearest = distance;
          hit = PortRef(d.id, i);
        }
      }
    }
    return hit;
  }

  QdcDevice? hitDevice(Offset point) {
    for (final d in _devices.reversed) {
      if (d.rect.contains(point)) return d;
    }
    return null;
  }

  void _remember([_Snapshot? snapshot]) {
    _history.add(snapshot ?? _Snapshot(this));
    if (_history.length > 40) _history.removeAt(0);
  }

  void seed(List<String> circuitNames) {
    if (initialized) return;
    initialized = true;
    _devices.addAll([
      const QdcDevice(
        id: 'supply-1',
        kind: DeviceKind.terminal,
        position: Offset(144, 62),
        label: 'ENTRADA',
        partId: 'qdc-entrada',
      ),
      const QdcDevice(
        id: 'supply-2',
        kind: DeviceKind.terminal,
        position: Offset(278, 62),
        label: 'SAÍDAS Q1–Q3',
        partId: 'qdc-saida',
      ),
      const QdcDevice(
        id: 'supply-3',
        kind: DeviceKind.terminal,
        position: Offset(412, 62),
        label: 'SAÍDAS Q4–Q6',
        partId: 'qdc-saida',
      ),
      const QdcDevice(
        id: 'main',
        kind: DeviceKind.breaker,
        position: Offset(142, 180),
        poles: 2,
        rating: 'C32',
        label: 'GERAL',
        partId: 'dj-2p-32',
      ),
      const QdcDevice(
        id: 'dps-1',
        kind: DeviceKind.dps,
        position: Offset(228, 180),
        label: 'DPS 1',
        rating: '275 V',
        partId: 'dps-275',
      ),
      const QdcDevice(
        id: 'dps-2',
        kind: DeviceKind.dps,
        position: Offset(272, 180),
        label: 'DPS 2',
        rating: '275 V',
        partId: 'dps-275',
      ),
      const QdcDevice(
        id: 'idr',
        kind: DeviceKind.idr,
        position: Offset(316, 180),
        poles: 4,
        rating: '63 A',
        label: 'IDR',
        partId: 'idr-4p',
      ),
      const QdcDevice(
        id: 'earth',
        kind: DeviceKind.earthBar,
        position: Offset(63, 387),
        label: 'PE',
        partId: 'barramento-terra',
      ),
      const QdcDevice(
        id: 'neutral',
        kind: DeviceKind.neutralBar,
        position: Offset(700, 387),
        label: 'N',
        partId: 'barramento-neutro',
      ),
      const QdcDevice(
        id: 'phase',
        kind: DeviceKind.phaseBar,
        position: Offset(railStart, 446),
        label: 'PENTE DE FASE',
        partId: 'barramento-fase',
      ),
    ]);
    for (var i = 0; i < circuitNames.length; i++) {
      _devices.add(
        QdcDevice(
          id: 'circuit-$i',
          kind: DeviceKind.breaker,
          position: Offset(
            railStart + (i % railModules) * moduleWidth,
            492 + (i ~/ railModules) * 260,
          ),
          label: 'Q${i + 1}',
          rating: 'DJ',
        ),
      );
    }
    // Layout study only: it does not specify an installation or manufacturer
    // terminal assignment. Keep outgoing circuits separate from the input;
    // never loop their outputs back into the supply for decorative routing.
    void sample(String a, int ai, String b, int bi, Color c, List<Offset> via) {
      _wires.add(
        WireData(
          id: 'wire-${_serial++}',
          from: PortRef(a, ai),
          to: PortRef(b, bi),
          color: c,
          via: via,
        ),
      );
    }

    sample('supply-1', 0, 'main', 0, wireRed, [
      const Offset(161, 140),
      const Offset(163, 140),
    ]);
    sample('supply-1', 1, 'main', 1, wireBlue, [
      const Offset(185, 130),
      const Offset(205, 130),
    ]);
    sample('main', 2, 'dps-1', 0, wireRed, [
      const Offset(163, 384),
      const Offset(132, 384),
      const Offset(132, 150),
      const Offset(249, 150),
    ]);
    sample('main', 3, 'dps-2', 0, wireBlue, [
      const Offset(205, 375),
      const Offset(120, 375),
      const Offset(120, 144),
      const Offset(293, 144),
    ]);
    sample('main', 3, 'idr', 0, wireBlue, [
      const Offset(205, 375),
      const Offset(120, 375),
      const Offset(120, 122),
      const Offset(337, 122),
    ]);
    sample('main', 2, 'idr', 3, wireRed, [
      const Offset(163, 384),
      const Offset(108, 384),
      const Offset(108, 155),
      const Offset(463, 155),
    ]);
    sample('idr', 7, 'phase', 0, wireRed, [
      const Offset(463, 410),
      const Offset(193, 410),
    ]);
    sample('dps-1', 1, 'earth', 2, wireGreen, [
      const Offset(249, 416),
      const Offset(104, 416),
      const Offset(104, 438),
    ]);
    sample('dps-2', 1, 'earth', 3, wireGreen, [
      const Offset(293, 430),
      const Offset(95, 430),
      const Offset(95, 457),
    ]);
    sample('idr', 4, 'neutral', 0, wireBlue, [
      const Offset(337, 394),
      const Offset(531, 394),
    ]);
    for (var i = 0; i < math.min(circuitNames.length, 6); i++) {
      sample('phase', i, 'circuit-$i', 0, wireRed, [
        Offset(193.0 + 24 * i, 480),
        Offset(163.0 + 44 * i, 480),
      ]);
      final lane = 580.0 + i * 5;
      sample(
        'circuit-$i',
        1,
        i < 3 ? 'supply-2' : 'supply-3',
        i % 3,
        i.isEven ? wireRed : wireBlack,
        [
          Offset(163.0 + 44 * i, 702.0 + i * 10),
          Offset(lane, 702.0 + i * 10),
          Offset(lane, 112.0 + i * 9),
          Offset((i < 3 ? 295.0 : 429.0) + (i % 3) * 24, 112.0 + i * 9),
        ],
      );
    }
    sample('earth', 0, 'supply-1', 2, wireGreen, [
      const Offset(22, 400),
      const Offset(22, 124),
      const Offset(209, 124),
    ]);
  }

  String add(QdcPart part) {
    final kind = kindForPart(part);
    if (kind == null) return '';
    _remember();
    final poles = partPoles(part);
    final rating = RegExp(r'(\d+)\s*A').firstMatch(part.name)?.group(1);
    final id = 'added-${_serial++}';
    var d = QdcDevice(
      id: id,
      kind: kind,
      position: const Offset(142, 492),
      poles: poles,
      label: part.name,
      rating: kind == DeviceKind.dps
          ? '275 V'
          : rating == null
          ? ''
          : kind == DeviceKind.breaker
          ? 'C$rating'
          : '$rating A',
      partId: part.id,
    );
    var found = false;
    final bottom = height + 260;
    final startY = kind == DeviceKind.terminal
        ? 62.0
        : kind == DeviceKind.phaseBar
        ? 446.0
        : 492.0;
    for (double y = startY; y <= bottom && !found; y += d.modular ? 260 : 64) {
      for (
        double x = railStart;
        x + d.size.width <= railStart + railUsableWidth;
        x += moduleWidth
      ) {
        final candidate = d.moved(Offset(x, y));
        if (!_devices.any((other) => other.rect.overlaps(candidate.rect))) {
          d = candidate;
          found = true;
          break;
        }
      }
    }
    _devices.add(d);
    notifyListeners();
    return id;
  }

  void beginMove() {
    _dragSnapshot = _Snapshot(this);
  }

  void move(String id, Offset target) {
    final index = _devices.indexWhere((d) => d.id == id);
    if (index == -1) return;
    final d = _devices[index];
    _devices[index] = d.moved(
      Offset(
        target.dx.clamp(12, designWidth - d.size.width - 12).toDouble(),
        target.dy.clamp(48, 4000).toDouble(),
      ),
    );
    notifyListeners();
  }

  void endMove(String id, {bool snap = true}) {
    final index = _devices.indexWhere((d) => d.id == id);
    if (index != -1 && snap && _devices[index].modular) {
      final d = _devices[index];
      final grid = Offset(
        ((d.position.dx - railStart) / moduleWidth).round() * moduleWidth +
            railStart,
        d.position.dy,
      );
      final rows = [180.0, for (double y = 492; y <= height; y += 260) y];
      final y = rows.reduce(
        (a, b) => (a - d.position.dy).abs() < (b - d.position.dy).abs() ? a : b,
      );
      final target = d.moved(
        Offset(
          grid.dx
              .clamp(railStart, railStart + railUsableWidth - d.size.width)
              .toDouble(),
          (y - d.position.dy).abs() < 40 ? y : d.position.dy,
        ),
      );
      if (!_devices.any(
        (other) => other.id != id && other.rect.overlaps(target.rect),
      )) {
        _devices[index] = target;
      }
    }
    final previous = _dragSnapshot;
    if (previous != null &&
        index != -1 &&
        previous.devices.any(
          (d) => d.id == id && d.position != _devices[index].position,
        )) {
      _remember(previous);
    }
    _dragSnapshot = null;
    notifyListeners();
  }

  void cancelMove() {
    if (_dragSnapshot != null) {
      _devices
        ..clear()
        ..addAll(_dragSnapshot!.devices);
      _wires
        ..clear()
        ..addAll(_dragSnapshot!.wires);
      _dragSnapshot = null;
      notifyListeners();
    }
  }

  bool connect(
    PortRef from,
    PortRef to,
    Color color, {
    List<Offset> via = const [],
    double section = 2.5,
    double lengthMeters = 0,
  }) {
    if (port(from) == null ||
        port(to) == null ||
        from == to ||
        _wires.any(
          (w) =>
              (w.from == from && w.to == to) || (w.from == to && w.to == from),
        )) {
      return false;
    }
    _remember();
    _wires.add(
      WireData(
        id: 'wire-${_serial++}',
        from: from,
        to: to,
        color: color,
        via: List.unmodifiable(via),
        section: section,
        lengthMeters: lengthMeters,
      ),
    );
    notifyListeners();
    return true;
  }

  void removeDevice(String id) {
    if (device(id) == null) return;
    _remember();
    _devices.removeWhere((d) => d.id == id);
    _wires.removeWhere((w) => w.from.deviceId == id || w.to.deviceId == id);
    notifyListeners();
  }

  void removeWire(String id) {
    if (!_wires.any((w) => w.id == id)) return;
    _remember();
    _wires.removeWhere((w) => w.id == id);
    notifyListeners();
  }

  /// Removes the complete visual assembly. The previous assembly remains in
  /// the undo history so an accidental reset can be recovered.
  void clearAll() {
    if (_devices.isEmpty && _wires.isEmpty) return;
    _remember();
    _devices.clear();
    _wires.clear();
    _dragSnapshot = null;
    initialized = true;
    notifyListeners();
  }

  WireData? wire(String id) {
    for (final w in _wires) {
      if (w.id == id) return w;
    }
    return null;
  }

  void updateWire(WireData value, {bool remember = true}) {
    final index = _wires.indexWhere((w) => w.id == value.id);
    if (index < 0 || port(value.from) == null || port(value.to) == null) return;
    if (remember) _remember();
    _wires[index] = value;
    notifyListeners();
  }

  void endWireEdit() {
    final before = _dragSnapshot;
    if (before != null && !listEquals(before.wires, _wires)) _remember(before);
    _dragSnapshot = null;
    notifyListeners();
  }

  /// Preserve pole correspondence (top/bottom) when replacing a device.
  PortRef? _remapPort(PortRef ref, QdcDevice old, QdcDevice replacement) {
    if (ref.deviceId != old.id) return ref;
    if (old.modular && replacement.modular) {
      final bottom = ref.index >= old.poles;
      final pole = bottom ? ref.index - old.poles : ref.index;
      return pole >= replacement.poles
          ? null
          : PortRef(old.id, pole + (bottom ? replacement.poles : 0));
    }
    return ref.index < replacement.terminals.length ? ref : null;
  }

  QdcDevice replacement(QdcDevice old, QdcPart part) => QdcDevice(
    id: old.id,
    kind: kindForPart(part)!,
    position: Offset(
      old.position.dx.clamp(
        12,
        designWidth - partPoles(part) * moduleWidth - 12,
      ),
      old.position.dy,
    ),
    label: old.label,
    poles: partPoles(part),
    partId: part.id,
    rating: kindForPart(part) == DeviceKind.breaker
        ? 'C${RegExp(r'(\d+)\s*A').firstMatch(part.name)?.group(1) ?? ''}'
        : kindForPart(part) == DeviceKind.idr
        ? '${RegExp(r'(\d+)\s*A').firstMatch(part.name)?.group(1) ?? ''} A'
        : old.rating,
  );

  int wiresLostByReplacement(String id, QdcPart part) {
    final old = device(id);
    if (old == null) return 0;
    final next = replacement(old, part);
    return _wires
        .where(
          (w) =>
              _remapPort(w.from, old, next) == null ||
              _remapPort(w.to, old, next) == null,
        )
        .length;
  }

  void replaceDevice(String id, QdcPart part) {
    final index = _devices.indexWhere((d) => d.id == id);
    if (index < 0 || kindForPart(part) == null) return;
    _remember();
    final old = _devices[index], next = replacement(_devices[index], part);
    _devices[index] = next;
    final mapped = <WireData>[];
    for (final w in _wires) {
      final a = _remapPort(w.from, old, next), b = _remapPort(w.to, old, next);
      if (a != null && b != null) mapped.add(w.copyWith(from: a, to: b));
    }
    _wires
      ..clear()
      ..addAll(mapped);
    notifyListeners();
  }

  bool get hasNeutralEarthLink => _wires.any((w) {
    final a = device(w.from.deviceId)?.kind, b = device(w.to.deviceId)?.kind;
    return a == DeviceKind.neutralBar && b == DeviceKind.earthBar ||
        b == DeviceKind.neutralBar && a == DeviceKind.earthBar;
  });

  void undo() {
    if (!canUndo) return;
    final snapshot = _history.removeLast();
    _devices
      ..clear()
      ..addAll(snapshot.devices);
    _wires
      ..clear()
      ..addAll(snapshot.wires);
    notifyListeners();
  }
}
