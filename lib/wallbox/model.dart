import 'dart:math' as math;
import '../budget/models.dart' show numberPt;

enum CheckState {
  open('Pendente'),
  reviewed('Conferido'),
  fix('Ajustar');

  const CheckState(this.label);
  final String label;
}

const items = [
  'Manual do carregador, tensão e corrente máxima configurada',
  'Demanda, capacidade da entrada, quadro e fases disponíveis',
  'Circuito dedicado, percurso, agrupamento e temperatura',
  'Condutor de proteção, aterramento e equipotencialização',
  'DR e proteção contra corrente residual contínua conforme o equipamento',
  'Proteção contra surtos, sobrecorrente e curto-circuito',
  'Regras da distribuidora, do condomínio e de segurança contra incêndio',
  'Resultados dos ensaios e registro de comissionamento',
];

enum Input {
  power('Potência máx. de entrada', 'kW'),
  voltage('Tensão do circuito', 'V'),
  factor('Fator de potência', '0 a 1'),
  plate('Corrente máx. de placa', 'A'),
  available('Corrente disponível por fase', 'A'),
  breaker('Disjuntor do circuito', 'A'),
  base('Capacidade tabelada do cabo', 'A'),
  temp('Fator de temperatura', 'Ft'),
  group('Fator de agrupamento', 'Fg'),
  length('Percurso de ida', 'm'),
  resistance('Resistência por condutor', 'Ω/km'),
  reactance('Reatância por condutor', 'Ω/km'),
  limit('Limite de queda do trecho', '%');

  const Input(this.label, this.unit);
  final String label, unit;
  double? parse(String s) {
    final t = s.trim();
    if (!RegExp(r'^(?:[0-9]+(?:[.,][0-9]+)?|[.,][0-9]+)$').hasMatch(t)) {
      return null;
    }
    final n = double.tryParse(t.replaceAll(',', '.'));
    if (n == null || !n.isFinite || n < 0 || (n == 0 && this != reactance)) {
      return null;
    }
    if ((this == factor || this == group) && n > 1 ||
        this == limit && n > 100) {
      return null;
    }
    return n;
  }
}

class Inspection {
  Inspection();
  Map<String, dynamic> toJson() => {
    'model': model,
    'vehicle': vehicle,
    'uc': uc,
    'technician': technician,
    'notes': notes,
    'reference': reference,
    'section': section,
    'protocol': protocol,
    'three': three,
    'fields': {for (final k in fields.keys) k.name: fields[k]},
    'checks': {for (var i = 0; i < items.length; i++) items[i]: checks[i].name},
  };
  Inspection.fromJson(Map<String, dynamic> data) {
    model = data['model'];
    vehicle = data['vehicle'];
    uc = data['uc'];
    technician = data['technician'];
    notes = data['notes'];
    reference = data['reference'];
    section = data['section'];
    protocol = data['protocol'];
    three = data['three'];
    for (final k in Input.values) {
      fields[k] = data['fields'][k.name] ?? '';
    }
    for (var i = 0; i < items.length; i++) {
      checks[i] = CheckState.values.byName(data['checks'][items[i]] ?? 'open');
    }
  }
  String model = '',
      vehicle = '',
      uc = '',
      technician = '',
      notes = '',
      reference = '',
      section = '',
      protocol = '';
  bool? three;
  final fields = <Input, String>{};
  final checks = List.filled(items.length, CheckState.open);
  int get reviewed => checks.where((e) => e == CheckState.reviewed).length;
  String get connection => switch (three) {
    true => 'Trifásico equilibrado',
    false => 'Dois condutores ativos',
    null => 'Ligação pendente',
  };
  double? value(Input key) => key.parse(fields[key] ?? '');
  double? get load {
    final p = value(Input.power),
        u = value(Input.voltage),
        fp = value(Input.factor);
    if (three == null || p == null || u == null || fp == null) return null;
    final current = 1000 * p / ((three! ? math.sqrt(3) : 1) * u * fp);
    return current.isFinite && current > 0 ? current : null;
  }

  // Both active input power and the plate current must be known for comparisons.
  double? get demand {
    final i = load, plate = value(Input.plate);
    return i == null || plate == null ? null : math.max(i, plate);
  }

  double? get capacity {
    final base = value(Input.base),
        ft = value(Input.temp),
        fg = value(Input.group);
    if (base == null || ft == null || fg == null) return null;
    final iz = base * ft * fg;
    return iz.isFinite && iz > 0 ? iz : null;
  }

  double? get drop {
    final length = value(Input.length),
        r = value(Input.resistance),
        x = value(Input.reactance),
        fp = value(Input.factor),
        i = demand,
        u = value(Input.voltage);
    if (i == null ||
        length == null ||
        r == null ||
        x == null ||
        fp == null ||
        u == null) {
      return null;
    }
    final percent =
        (three! ? math.sqrt(3) : 2) *
        i *
        length /
        1000 *
        (r * fp + x * math.sqrt(1 - fp * fp)) *
        100 /
        u;
    return percent.isFinite ? percent : null;
  }

  List<String> get alerts {
    final i = demand,
        available = value(Input.available),
        iz = capacity,
        breaker = value(Input.breaker),
        pct = drop,
        limit = value(Input.limit);
    return [
      if (i != null && available != null && i > available)
        'Corrente acima da disponibilidade informada.',
      if (i != null && breaker != null && i > breaker)
        'Corrente acima do valor nominal do disjuntor.',
      if (iz != null && breaker != null && breaker > iz)
        'Disjuntor acima da capacidade corrigida do cabo.',
      if (i != null && iz != null && i > iz)
        'Corrente acima da capacidade corrigida do cabo.',
      if (pct != null && limit != null && pct > limit)
        'Queda de tensão acima do limite informado.',
      if (checks.contains(CheckState.fix))
        'Há itens marcados para ajuste na vistoria.',
    ];
  }

  List<String> get missing => [
    if (model.trim().isEmpty) 'Modelo do carregador',
    if (three == null) 'Ligação',
    for (final k in Input.values)
      if (value(k) == null) k.label,
    if (section.trim().isEmpty) 'Cabo e método',
    if (reference.trim().isEmpty) 'Referência técnica',
    if (technician.trim().isEmpty) 'Responsável',
    if (checks.contains(CheckState.open)) 'Checklist',
  ];
  String get summary => alerts.isNotEmpty
      ? 'Revisão necessária'
      : missing.isNotEmpty || demand == null || drop == null || capacity == null
      ? 'Conferência incompleta'
      : 'Dados preenchidos';
  String displayed(double? n, String unit) =>
      n == null ? 'Pendente' : '${numberPt(n)} $unit';
  Map<String, String> get readings => {
    'Corrente calculada': displayed(load, 'A'),
    'Maior entre cálculo e placa': displayed(demand, 'A'),
    'Capacidade corrigida': displayed(capacity, 'A'),
    'Queda no trecho': displayed(drop, '%'),
  };
}

const warning =
    'Triagem preliminar. A ficha não aprova a instalação nem autoriza energização. Exige avaliação profissional, projeto, manual e normas aplicáveis.';
const assumptions =
    'CA senoidal em regime permanente. Use potência ativa máxima de entrada e FP de deslocamento. Em trifásico, considere cargas equilibradas e tensão entre fases. Informe a disponibilidade da fase mais limitada e os dados do cabo na temperatura de operação.';
const formulas =
    'I = 1000 P / (k U FP), com k = 1 ou raiz de 3 em trifásico. Para comparar, usa-se a maior corrente entre cálculo e placa. Iz = Itab x Ft x Fg. Verificação parcial de corrente, disjuntor e Iz. Queda (%) = 100 m I L (R FP + X raiz(1 - FP²)) / (1000 U), com L em metros e m = 2 ou raiz de 3 em trifásico.';
