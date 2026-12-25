import 'dart:math' as math;
import 'package:flutter/foundation.dart';

String numberPt(double value, [int decimals = 2]) {
  final parts = value.toStringAsFixed(decimals).split('.');
  parts[0] = parts[0].replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]}.',
  );
  return parts.join(',');
}

String money(double value) => 'R\$ ${numberPt(value)}';
double? parseDecimal(String value) {
  var v = value.trim().replaceAll('R\$', '').replaceAll(' ', '');
  if (v.contains(',')) v = v.replaceAll('.', '').replaceAll(',', '.');
  final result = double.tryParse(v);
  return result != null && result.isFinite && result >= 0 ? result : null;
}

class MaterialInput {
  const MaterialInput({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.price,
    this.note = '',
    this.additive = false,
    this.pending = false,
  });
  final String id, name, unit, note;
  final double quantity, price;

  /// Cable in the panel is additional to the outgoing circuit cable.
  final bool additive;
  final bool pending;
}

class QuoteEdit {
  const QuoteEdit({
    required this.name,
    required this.unit,
    required this.price,
    required this.note,
    this.quantity,
  });
  final String name, unit, note;
  final double price;
  final double? quantity;
}

class QuoteLine {
  const QuoteLine({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    required this.price,
    required this.note,
    this.dimensioner = 0,
    this.qdc = 0,
    this.automaticQuantity = 0,
    this.manual = false,
    this.overridden = false,
    this.pending = false,
  });
  final String id, name, unit, note;
  final double quantity, price, dimensioner, qdc, automaticQuantity;
  final bool manual, overridden, pending;
  int get cents => (quantity * price * 100).round();
  double get total => cents / 100;
}

class QuoteSnapshot {
  const QuoteSnapshot({
    required this.project,
    required this.client,
    required this.company,
    required this.contact,
    required this.clientPhone,
    required this.notes,
    required this.validity,
    required this.lines,
    required this.date,
    required this.sumSources,
    this.manualOnly = false,
    this.clientDocument = '',
    this.clientEmail = '',
    this.clientAddress = '',
    this.clientCity = '',
    this.clientNotes = '',
  });
  final String project, client, company, contact, notes, validity;
  final String clientDocument,
      clientPhone,
      clientEmail,
      clientAddress,
      clientCity,
      clientNotes;
  final DateTime date;
  final List<QuoteLine> lines;
  final bool sumSources, manualOnly;
  double get total => lines.fold<int>(0, (n, l) => n + l.cents) / 100;
  int get pending => lines.where((l) => l.pending || l.price == 0).length;
}

class QuoteController extends ChangeNotifier {
  List<MaterialInput> _dimensioner = [], _qdc = [];
  final Map<String, QuoteEdit> _edits = {};
  final Set<String> _excluded = {};
  final Map<String, QuoteLine> _manual = {};
  int _serial = 0;
  bool sumSources = false;
  bool manualOnly = false;

  void setManualOnly(bool value) {
    manualOnly = value;
    notifyListeners();
  }

  bool get hasWallbox => _manual.containsKey('wallbox-service');

  void includeWallbox(String model) {
    // Reopening the estimate must preserve price, quantity and edits.
    _manual.putIfAbsent(
      'wallbox-service',
      () => QuoteLine(
        id: 'wallbox-service',
        name: 'Instalação de Wallbox',
        unit: 'serv.',
        quantity: 1,
        price: 0,
        note: [
          if (model.trim().isNotEmpty) model.trim(),
          'Escopo e execução sujeitos à avaliação técnica.',
        ].join(' • '),
        manual: true,
      ),
    );
    setManualOnly(true);
  }

  int conductorsPerRun = 3;
  String project = 'Minha instalação',
      client = '',
      company = 'MS Elétrica & Tech',
      contact = '';
  String clientDocument = '',
      clientPhone = '',
      clientEmail = '',
      clientAddress = '',
      clientCity = '';
  String clientNotes = '';
  String notes =
      'Preços estimados. Confirmar especificações, quantitativos e condições de execução.';
  String validity = 'A combinar';
  bool get hasExcluded => _excluded.isNotEmpty;

  void updateClient({
    String? name,
    String? document,
    String? email,
    String? phone,
    String? address,
    String? city,
    String? notes,
  }) {
    if (name != null) client = name;
    if (document != null) clientDocument = document;
    if (email != null) clientEmail = email;
    if (phone != null) clientPhone = phone;
    if (address != null) clientAddress = address;
    if (city != null) clientCity = city;
    if (notes != null) clientNotes = notes;
    notifyListeners();
  }

  void synchronize(
    List<MaterialInput> dimensioner,
    List<MaterialInput> qdc, {
    bool notify = true,
  }) {
    _dimensioner = List.of(dimensioner);
    _qdc = List.of(qdc);
    if (notify) notifyListeners();
  }

  List<QuoteLine> get lines {
    if (manualOnly) return _manual.values.toList();
    final all = <String, MaterialInput>{};
    final a = <String, double>{}, b = <String, double>{};
    final notesById = <String, Set<String>>{};
    for (final pair in [(_dimensioner, a), (_qdc, b)]) {
      for (final item in pair.$1) {
        all.putIfAbsent(item.id, () => item);
        pair.$2.update(
          item.id,
          (v) => v + item.quantity,
          ifAbsent: () => item.quantity,
        );
        if (item.note.isNotEmpty) (notesById[item.id] ??= {}).add(item.note);
      }
    }
    final result = <QuoteLine>[];
    for (final entry in all.entries) {
      final id = entry.key, base = entry.value, edit = _edits[id];
      if (_excluded.contains(id)) continue;
      final fromA = a[id] ?? 0, fromB = b[id] ?? 0;
      final suggested = sumSources || base.additive
          ? fromA + fromB
          : math.max(fromA, fromB);
      result.add(
        QuoteLine(
          id: id,
          name: edit?.name ?? base.name,
          unit: edit?.unit ?? base.unit,
          quantity: edit?.quantity ?? suggested,
          price: edit?.price ?? base.price,
          note: edit?.note ?? (notesById[id] ?? {}).join(' • '),
          dimensioner: fromA,
          qdc: fromB,
          automaticQuantity: suggested,
          overridden: edit?.quantity != null,
          pending:
              (edit?.quantity ?? suggested) == 0 ||
              edit?.quantity == null &&
                  [
                    ..._dimensioner,
                    ..._qdc,
                  ].any((m) => m.id == id && m.pending),
        ),
      );
    }
    result.addAll(_manual.values);
    return result;
  }

  double get total => lines.fold<int>(0, (n, l) => n + l.cents) / 100;
  void edit(QuoteLine item, QuoteEdit edit) {
    if (item.manual) {
      _manual[item.id] = QuoteLine(
        id: item.id,
        name: edit.name,
        unit: edit.unit,
        quantity: edit.quantity ?? item.quantity,
        price: edit.price,
        note: edit.note,
        manual: true,
      );
    } else {
      _edits[item.id] = edit;
    }
    notifyListeners();
  }

  void addManual({
    required String name,
    required String unit,
    required double quantity,
    required double price,
    String note = '',
  }) {
    final id = 'manual-${_serial++}';
    _manual[id] = QuoteLine(
      id: id,
      name: name,
      unit: unit,
      quantity: quantity,
      price: price,
      note: note,
      manual: true,
    );
    notifyListeners();
  }

  void remove(QuoteLine line) {
    if (line.manual) {
      _manual.remove(line.id);
    } else {
      _excluded.add(line.id);
    }
    notifyListeners();
  }

  void restoreExcluded() {
    _excluded.clear();
    notifyListeners();
  }

  /// Clears quote items and customizations while preserving the client
  /// profile, so a new material list can still be exported for the same job.
  void clearAll() {
    if (manualOnly) {
      _manual.clear();
      notifyListeners();
      return;
    }
    _excluded.addAll([
      ..._dimensioner.map((item) => item.id),
      ..._qdc.map((item) => item.id),
    ]);
    _edits.clear();
    _manual.clear();
    notifyListeners();
  }

  void resetLine(QuoteLine line) {
    _edits.remove(line.id);
    notifyListeners();
  }

  void setSumSources(bool value) {
    sumSources = value;
    notifyListeners();
  }

  QuoteSnapshot snapshot() => QuoteSnapshot(
    project: project,
    client: client,
    company: company,
    contact: contact,
    clientDocument: clientDocument,
    clientPhone: clientPhone,
    clientEmail: clientEmail,
    clientAddress: clientAddress,
    clientCity: clientCity,
    clientNotes: clientNotes,
    notes: notes,
    validity: validity,
    lines: List.unmodifiable(lines),
    date: DateTime.now(),
    sumSources: sumSources,
    manualOnly: manualOnly,
  );
}
