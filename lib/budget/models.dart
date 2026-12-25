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
String quantityPt(double n) =>
    numberPt(n, (n * 1000).round() % 10 == 0 ? 2 : 3);

double? parseDecimal(String value, {int decimals = 2}) {
  final text = value.trim().replaceFirst(RegExp(r'^R\$\s*'), '');
  if (!RegExp(
    r'^(?:\d{1,3}(?:\.\d{3})+,\d+|\d+(?:[.,]\d+)?|[.,]\d+)$',
  ).hasMatch(text)) {
    return null;
  }
  final normalized = text.contains(',')
      ? text.replaceAll('.', '').replaceFirst(',', '.')
      : text;
  if (normalized.contains('.') &&
      normalized.split('.').last.length > decimals) {
    return null;
  }
  final n = double.tryParse(normalized);
  return n != null && n.isFinite && n >= 0 && n <= 999999999.99 ? n : null;
}

class MaterialInput {
  const MaterialInput({
    required this.id,
    required this.name,
    required this.unit,
    required this.quantity,
    this.note = '',
    this.pending = false,
  });
  final String id, name, unit, note;
  final double quantity;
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
  });
  final String id, name, unit, note;
  final double quantity, price;
  bool get pending => price == 0 || quantity <= 0;
  // Multiply integer thousandths by integer cents to avoid errors at half a cent.
  int get cents {
    final product =
        BigInt.from((quantity * 1000).round()) *
        BigInt.from((price * 100).round());
    return ((product + BigInt.from(500)) ~/ BigInt.from(1000)).toInt();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'note': note,
    'qty': quantity,
    'price': price,
  };
  factory QuoteLine.fromJson(Map<String, dynamic> m) => QuoteLine(
    id: m['id'],
    name: m['name'],
    unit: m['unit'],
    note: m['note'],
    quantity: (m['qty'] as num).toDouble(),
    price: (m['price'] as num).toDouble(),
  );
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
  double get total => lines.fold<int>(0, (n, l) => n + l.cents) / 100;
  int get pending => lines.where((l) => l.pending || l.price == 0).length;
}

class QuoteController extends ChangeNotifier {
  final Map<String, QuoteLine> _items = {};
  int _serial = 0;
  QuoteController();
  QuoteController.fromJson(Map<String, dynamic> m) {
    client = m['client'];
    clientPhone = m['phone'];
    clientAddress = m['address'];
    clientDocument = m['document'];
    clientCity = m['city'];
    clientNotes = m['clientNotes'];
    clientEmail = m['email'];
    project = m['project'];
    company = m['company'];
    contact = m['contact'];
    validity = m['validity'];
    notes = m['notes'];
    _serial = m['serial'];
    for (final row in m['items'] as List) {
      final line = QuoteLine.fromJson(row);
      _items[line.id] = line;
    }
  }
  Map<String, dynamic> toJson() => {
    'client': client,
    'phone': clientPhone,
    'address': clientAddress,
    'document': clientDocument,
    'city': clientCity,
    'clientNotes': clientNotes,
    'email': clientEmail,
    'project': project,
    'company': company,
    'contact': contact,
    'validity': validity,
    'notes': notes,
    'serial': _serial,
    'items': lines.map((v) => v.toJson()).toList(),
  };
  String project = '',
      client = '',
      company = 'MS Elétrica & Tech',
      contact = '';
  String clientDocument = '',
      clientPhone = '',
      clientEmail = '',
      clientAddress = '',
      clientCity = '';
  String clientNotes = '';
  String notes = '';
  String validity = '';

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

  List<QuoteLine> get lines => List.unmodifiable(_items.values);
  double get total =>
      _items.values.fold<int>(0, (n, line) => n + line.cents) / 100;
  void changed() => notifyListeners();

  void edit(QuoteLine item, QuoteEdit edit) {
    if (!_items.containsKey(item.id)) return;
    _items[item.id] = QuoteLine(
      id: item.id,
      name: edit.name,
      unit: edit.unit,
      price: edit.price,
      quantity: edit.quantity ?? item.quantity,
      note: edit.note,
    );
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
    _items[id] = QuoteLine(
      id: id,
      name: name,
      unit: unit,
      quantity: quantity,
      price: price,
      note: note,
    );
    notifyListeners();
  }

  void remove(QuoteLine line) {
    _items.remove(line.id);
    notifyListeners();
  }

  void clearAll() {
    _items.clear();
    notifyListeners();
  }

  QuoteSnapshot snapshot() => QuoteSnapshot(
    project: project.trim().isEmpty ? 'Orçamento de serviços' : project,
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
    validity: validity.trim().isEmpty ? 'A combinar' : validity,
    lines: List.unmodifiable(lines),
    date: DateTime.now(),
  );
}
