import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../budget/models.dart';
import '../wallbox/model.dart';

enum Stage {
  contact('Primeiro contato'),
  visit('Visita marcada'),
  quoted('Orçamento feito'),
  awaiting('Aguardando fechamento'),
  closed('Fechado'),
  scheduled('Serviço agendado'),
  working('Em execução'),
  done('Concluído'),
  lost('Não fechado');

  const Stage(this.label);
  final String label;
}

class StageChange {
  final Stage stage;
  final DateTime at;
  StageChange(this.stage, this.at);
  Map<String, dynamic> toJson() => {
    'stage': stage.name,
    'at': at.toUtc().toIso8601String(),
  };
  StageChange.fromJson(Map<String, dynamic> m)
    : stage = Stage.values.byName(m['stage']),
      at = DateTime.parse(m['at']).toLocal();
}

class Customer {
  final String id;
  final QuoteController quote;
  Inspection visit;
  String internalNote;
  final List<StageChange> history;
  Stage get stage => history.last.stage;
  Customer(this.id, this.quote, this.visit, Stage initial, this.internalNote)
    : history = [StageChange(initial, DateTime.now())];
  Customer.fromJson(Map<String, dynamic> m)
    : id = m['id'],
      quote = QuoteController.fromJson(m['quote']),
      visit = Inspection.fromJson(m['visit']),
      internalNote = m['internal'] ?? '',
      history = (m['history'] as List)
          .map((v) => StageChange.fromJson(v))
          .toList() {
    if (history.isEmpty || id.isEmpty) {
      throw const FormatException('Cadastro incompleto');
    }
  }
  Map<String, dynamic> toJson() => {
    'id': id,
    'quote': quote.toJson(),
    'visit': visit.toJson(),
    'internal': internalNote,
    'history': history.map((v) => v.toJson()).toList(),
  };
}

abstract interface class LocalStore {
  Future<String?> read();
  Future<void> write(String value);
}

class DeviceStore implements LocalStore {
  const DeviceStore();
  static const _vault = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );
  static const _key = 'eletrodimensiona.ms.carteira.v1';
  @override
  Future<String?> read() async {
    final value = await _vault.read(key: _key);
    // Some platforms report unreadable entries as null. Do not treat them as a blank book.
    if (value == null && await _vault.containsKey(key: _key)) {
      throw const FormatException(
        'Não foi possível recuperar o cadastro existente.',
      );
    }
    return value;
  }

  @override
  Future<void> write(String value) => _vault.write(key: _key, value: value);
}

enum SaveState { saved, saving, failed, conflict }

/// Keep each client's proposal and inspection together. Only a single write may
/// run at once, and it is followed by the latest revision if the draft changed.
class ClientBook extends ChangeNotifier {
  ClientBook([this._store]) {
    _loose.addListener(save);
  }
  final LocalStore? _store;
  QuoteController _loose = QuoteController();
  Inspection _visit = Inspection();
  final List<Customer> _records = [];
  List<Customer> get records => List.unmodifiable(_records);
  Customer? _active;
  Customer? get active => _active;
  QuoteController get quote => _active?.quote ?? _loose;
  Inspection get visit => _active?.visit ?? _visit;
  int _revision = 0;
  bool _disposed = false;
  String? _previous;
  Future<void>? _running;
  final state = ValueNotifier(SaveState.saved);

  static Future<ClientBook> open(LocalStore store) async {
    final book = ClientBook(store);
    final source = await store.read();
    if (source == null) return book;
    final json = jsonDecode(source) as Map<String, dynamic>;
    if (json['version'] != 1) {
      throw const FormatException('Versão de arquivo desconhecida');
    }
    book._previous = source;
    book._loose.dispose();
    book._loose = QuoteController.fromJson(json['draft'])
      ..addListener(book.save);
    book._visit = Inspection.fromJson(json['visit']);
    for (final raw in json['customers'] as List) {
      final c = Customer.fromJson(raw);
      c.quote.addListener(book.save);
      book._records.add(c);
    }
    if (json['active'] != null) {
      book._active = book._records.singleWhere((r) => r.id == json['active']);
    }
    return book;
  }

  String _snapshot() => jsonEncode({
    'version': 1,
    'active': _active?.id,
    'draft': _loose.toJson(),
    'visit': _visit.toJson(),
    'customers': _records.map((e) => e.toJson()).toList(),
  });

  void save() {
    if (_disposed || _store == null) return;
    _revision++;
    if (_running != null) return;
    state.value = SaveState.saving;
    _running = _flush();
  }

  Future<void> _flush() async {
    try {
      while (true) {
        final revision = _revision;
        final encoded = _snapshot();
        if (await _store!.read() != _previous) {
          if (!_disposed) state.value = SaveState.conflict;
          return;
        }
        await _store.write(encoded);
        _previous = encoded;
        if (revision == _revision) {
          if (!_disposed) state.value = SaveState.saved;
          return;
        }
      }
    } catch (_) {
      if (!_disposed) state.value = SaveState.failed;
    } finally {
      _running = null;
    }
  }

  Future<void> get settled async {
    await _running;
  }

  void _refresh() {
    save();
    notifyListeners();
  }

  void select(Customer? record) {
    if (_active == record) return;
    _active = record;
    _refresh();
  }

  void changeStage(Customer c, Stage next) {
    if (c.stage == next) return;
    c.history.add(StageChange(next, DateTime.now()));
    _refresh();
  }

  void clearVisit() {
    if (active == null) {
      _visit = Inspection();
    } else {
      active!.visit = Inspection();
    }
    _refresh();
  }

  void submit({
    Customer? existing,
    required Stage stage,
    required String name,
    String phone = '',
    String email = '',
    String document = '',
    String address = '',
    String city = '',
    String notes = '',
    String internal = '',
  }) {
    if (name.trim().isEmpty) throw ArgumentError('Nome obrigatório');
    final Customer c;
    if (existing == null) {
      final attach = active == null;
      c = Customer(
        DateTime.now().microsecondsSinceEpoch.toString(),
        attach ? _loose : QuoteController(),
        attach ? _visit : Inspection(),
        stage,
        internal,
      );
      if (attach) {
        _loose = QuoteController()..addListener(save);
        _visit = Inspection();
      } else {
        c.quote.addListener(save);
      }
      _records.insert(0, c);
      _active = c;
    } else {
      c = existing;
      if (c.stage != stage) c.history.add(StageChange(stage, DateTime.now()));
      c.internalNote = internal;
    }
    c.quote.updateClient(
      name: name.trim(),
      phone: phone.trim(),
      email: email.trim(),
      document: document.trim(),
      address: address.trim(),
      city: city.trim(),
      notes: notes.trim(),
    );
    notifyListeners();
  }

  void delete(Customer c) {
    if (!_records.remove(c)) return;
    if (_active == c) _active = null;
    c.quote.dispose();
    _refresh();
  }

  @override
  void dispose() {
    _disposed = true;
    _loose.dispose();
    for (final r in _records) {
      r.quote.dispose();
    }
    state.dispose();
    super.dispose();
  }
}
