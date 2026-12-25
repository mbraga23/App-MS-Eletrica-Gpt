import 'dart:async';
import 'package:eletro_dimensiona/client/book.dart';
import 'package:eletro_dimensiona/wallbox/model.dart';
import 'package:flutter_test/flutter_test.dart';

class Store implements LocalStore {
  String? value;
  bool fail = false;
  Completer<void>? delay;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String data) async {
    if (fail) throw StateError('Falha ao gravar');
    await delay?.future;
    value = data;
  }
}

void main() {
  test(
    'Reabrir conserva dados, status e rascunhos sem misturar clientes',
    () async {
      final disk = Store();
      final b = await ClientBook.open(disk);
      b.quote.addManual(
        name: 'Mão de obra',
        unit: 'un',
        quantity: 1,
        price: 75,
      );
      b.visit.model = 'A';
      b.visit.fields[Input.power] = '7,2';
      b.submit(
        stage: Stage.quoted,
        name: 'Cliente A',
        phone: '123',
        internal: 'Retornar terça',
      );
      final first = b.active!;
      b.changeStage(first, Stage.awaiting);
      b.changeStage(first, Stage.awaiting);
      b.submit(stage: Stage.closed, name: 'Cliente B');
      expect(b.quote.total, 0);
      expect(b.visit.model, isEmpty);
      b.quote.addManual(name: 'Projeto', unit: 'h', quantity: 2, price: 80);
      b.visit.model = 'B';
      b.visit.checks[1] = CheckState.fix;
      b.save();
      await b.settled;
      b.dispose();
      final reloaded = await ClientBook.open(disk);
      expect(reloaded.records.length, 2);
      expect(reloaded.quote.client, 'Cliente B');
      expect(reloaded.quote.total, 160);
      expect(reloaded.visit.checks[1], CheckState.fix);
      reloaded.select(reloaded.records.last);
      expect(reloaded.quote.client, 'Cliente A');
      expect(reloaded.active!.history.map((e) => e.stage), [
        Stage.quoted,
        Stage.awaiting,
      ]);
      expect(reloaded.quote.total, 75);
      expect(reloaded.active!.internalNote, 'Retornar terça');
      expect(reloaded.quote.snapshot().clientNotes, isEmpty);
      expect(reloaded.visit.model, 'A');
      expect(reloaded.visit.value(Input.power), 7.2);
      reloaded.quote.addManual(
        name: 'Deslocamento',
        unit: 'un',
        quantity: 1,
        price: 10,
      );
      expect(reloaded.quote.total, 85);
      reloaded.delete(reloaded.records.first);
      await reloaded.settled;
      final last = await ClientBook.open(disk);
      expect(last.records.single.quote.client, 'Cliente A');
      expect(last.quote.total, 85);
      last.dispose();
      reloaded.dispose();
    },
  );
  test('Salvar em sequência aguarda os dados mais novos', () async {
    final store = Store()..delay = Completer<void>();
    final b = await ClientBook.open(store);
    b.submit(name: 'Teste', stage: Stage.contact);
    await Future<void>.delayed(Duration.zero);
    b.changeStage(b.active!, Stage.closed);
    b.quote.addManual(name: 'Item', unit: 'un', quantity: 2, price: 5.25);
    store.delay!.complete();
    await b.settled;
    final latest = await ClientBook.open(store);
    expect(latest.quote.total, 10.50);
    expect(latest.active!.stage, Stage.closed);
    expect(b.state.value, SaveState.saved);
    b.dispose();
    latest.dispose();
  });
  test('Falha de armazenamento sinaliza e permite tentar outra vez', () async {
    final store = Store()..fail = true;
    final b = await ClientBook.open(store);
    b.submit(name: 'Sem rede', stage: Stage.visit);
    await b.settled;
    expect(b.state.value, SaveState.failed);
    store.fail = false;
    b.save();
    await b.settled;
    expect(b.state.value, SaveState.saved);
    expect(store.value, isNotNull);
    b.dispose();
  });
  test('Uma aba antiga não substitui uma alteração já salva', () async {
    final store = Store();
    final first = await ClientBook.open(store),
        second = await ClientBook.open(store);
    first.submit(name: 'Atual', stage: Stage.done);
    await first.settled;
    second.submit(name: 'Anterior', stage: Stage.contact);
    await second.settled;
    expect(second.state.value, SaveState.conflict);
    expect((await ClientBook.open(store)).quote.client, 'Atual');
    first.dispose();
    second.dispose();
  });
  test('Arquivo desconhecido não é apagado', () async {
    final s = Store()..value = '{"version":10}';
    await expectLater(ClientBook.open(s), throwsFormatException);
    expect(s.value, '{"version":10}');
  });
}
