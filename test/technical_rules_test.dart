import 'package:flutter_test/flutter_test.dart';

import 'package:eletro_dimensiona/main.dart';

void main() {
  test('A tensão disponível depende da rede e das fases escolhidas', () {
    expect(supplyVoltages('127/220 V', 1), [127]);
    expect(supplyVoltages('127/220 V', 2), [127, 220]);
    expect(supplyVoltages('220/380 V', 1), [220]);
    expect(supplyVoltages('220/380 V', 3), [220, 380]);
    expect(supplyVoltages('220/380 V', 3).contains(127), isFalse);
    expect(supplyVoltages('Outra rede', 2), isEmpty);
    expect(parseFiniteElectricalNumber('1e300'), isNull);
  });

  test('Sem indicação de alimentador fora da tabela disponível', () {
    expect(feederForDemand(10), isNotNull);
    expect(feederForDemand(100000), isNull);
    expect(feederForDemand(double.infinity), isNull);
    expect(feederForDemand(double.nan), isNull);
    expect(feederForDemand(-1), isNull);
  });
  test('enforces Ib ≤ In ≤ Iz corrected and the commercial floors', () {
    const shower = LoadItem(
      type: LoadType.tue,
      name: 'Chuveiro elétrico',
      quantity: 1,
      power: 5500,
      voltage: 220,
      length: 0,
      powerFactor: 1,
    );
    final showerProtection = selectProtectionFor(shower, 25, 1);
    expect(showerProtection.valid, isTrue);
    expect(showerProtection.conductor.section, 4);
    expect(showerProtection.breaker, 32);

    const outlet = LoadItem(
      type: LoadType.outlet,
      name: 'TUG geral',
      quantity: 1,
      power: 1800,
      voltage: 127,
      length: 0,
      powerFactor: 1,
    );
    final outletProtection = selectProtectionFor(outlet, 14.2, 1);
    expect(outletProtection.valid, isTrue);
    expect(outletProtection.conductor.section, 2.5);
    expect(outletProtection.breaker, 16);

    // With four or more circuits in the same conduit, 2,5 mm² no longer
    // supports a 16 A TUG after Fg=0,65; the algorithm raises the bitola.
    final groupedOutlet = selectProtectionFor(outlet, 14.2, .65);
    expect(groupedOutlet.valid, isTrue);
    expect(groupedOutlet.conductor.section, 4);
    expect(groupedOutlet.breaker, 16);

    const lighting = LoadItem(
      type: LoadType.lighting,
      name: 'Iluminação',
      quantity: 1,
      power: 500,
      voltage: 127,
      length: 0,
      powerFactor: 1,
    );
    final lightingProtection = selectProtectionFor(lighting, 3.94, 1);
    expect(lightingProtection.valid, isTrue);
    expect(lightingProtection.conductor.section, 1.5);
    expect(lightingProtection.breaker, 10);
    expect(isInductiveElectricalLoad('Micro-ondas'), isTrue);
  });
}
