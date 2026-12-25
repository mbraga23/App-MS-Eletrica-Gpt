import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'qdc/models.dart';
import 'qdc/editor.dart';
import 'catalog.dart' show qdcCatalog, catalogPart;
export 'catalog.dart' show qdcCatalog;
import 'budget/models.dart';
import 'budget/page.dart';
import 'client/page.dart';
import 'guide/page.dart';
import 'client/book.dart';
import 'wallbox/page.dart';

const navy = Color(0xFF0B1F3A);
const navy2 = Color(0xFF12335D);
const blue = Color(0xFF1769E0);
const green = Color(0xFF16A36B);
const yellow = Color(0xFFFFC928);
const ink = Color(0xFF152238);
const muted = Color(0xFF64748B);
const line = Color(0xFFDCE4EE);
const pale = Color(0xFFF5F8FC);

enum LoadType { lighting, outlet, specific, tue, equipment }

String loadTypeLabel(LoadType type) {
  switch (type) {
    case LoadType.lighting:
      return 'Iluminação';
    case LoadType.outlet:
      return 'Tomadas (TUG)';
    case LoadType.specific:
      return 'Carga específica';
    case LoadType.tue:
      return 'TUE (carga específica)';
    case LoadType.equipment:
      return 'Equipamento';
  }
}

class LoadItem {
  const LoadItem({
    required this.type,
    required this.name,
    required this.quantity,
    required this.power,
    required this.voltage,
    required this.length,
    required this.powerFactor,
    this.groupingCircuits = 1,
    this.applyGrouping = true,
  });
  final LoadType type;
  final String name;
  final int quantity;
  final double power;
  final int voltage;
  final double length;

  /// Power factor entered as a decimal (0.95 = 95%).
  final double powerFactor;

  /// Number of circuits sharing the relevant conduit/section.
  final int groupingCircuits;

  /// False means the user identified this section as an exclusive conduit.
  final bool applyGrouping;
}

class ConductorChoice {
  const ConductorChoice(this.section, this.capacity);
  final double section;

  /// Iz in amperes for the selected reference method and conductor count.
  final double capacity;
}

class ProtectionChoice {
  const ProtectionChoice({
    required this.conductor,
    required this.breaker,
    required this.valid,
  });
  final ConductorChoice conductor;
  final int breaker;
  final bool valid;
}

class CircuitResult {
  const CircuitResult({
    required this.load,
    required this.index,
    required this.totalPower,
    required this.current,
    required this.designCurrent,
    required this.conductor,
    required this.breaker,
    required this.poles,
    required this.phase,
    required this.needsDr,
    required this.breakerCurve,
    required this.groupingFactor,
    required this.temperatureFactor,
    required this.fictitiousCurrent,
    required this.voltageDropPercent,
    required this.voltageDropVolts,
    required this.conductorAdequate,
    required this.voltageDropAdequate,
    required this.highVoltageRecommendation,
    required this.kitchenServiceWarning,
    required this.protectionValid,
    required this.tugSplitRecommendation,
  });
  final LoadItem load;
  final int index;
  final double totalPower;
  final double current;
  final double designCurrent;
  final ConductorChoice conductor;
  final int breaker;
  final int poles;
  final String phase;
  final bool needsDr;
  final String breakerCurve;
  final double groupingFactor, temperatureFactor, fictitiousCurrent;
  final double? voltageDropPercent, voltageDropVolts;
  final bool conductorAdequate, voltageDropAdequate;
  final bool highVoltageRecommendation, kitchenServiceWarning;
  final bool protectionValid, tugSplitRecommendation;
}

class Calculation {
  const Calculation(
    this.circuits,
    this.phaseLoads, {
    required this.demandFactor,
    required this.feederCurrent,
    required this.feederConductor,
    required this.feederVoltageDropPercent,
    required this.feederVoltageDropVolts,
  });
  final List<CircuitResult> circuits;
  final Map<int, double> phaseLoads;
  final double demandFactor, feederCurrent;
  final ConductorChoice? feederConductor;
  final double? feederVoltageDropPercent, feederVoltageDropVolts;
}

String normalizeElectricalName(String value) => value
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('à', 'a')
    .replaceAll('ã', 'a')
    .replaceAll('â', 'a')
    .replaceAll('é', 'e')
    .replaceAll('ê', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ô', 'o')
    .replaceAll('õ', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ç', 'c');

double? parseFiniteElectricalNumber(String value) {
  if (!RegExp(
    r'^[+-]?(?:[0-9]+(?:[.,][0-9]+)?|[.,][0-9]+)$',
  ).hasMatch(value.trim())) {
    return null;
  }
  final number = double.tryParse(value.trim().replaceAll(',', '.'));
  return number != null && number.isFinite ? number : null;
}

/// All percentage fields in the UI use 1 = 1%, 95 = 95%, 100 = 100%.
double? parseElectricalPercentage(String value) {
  final number = parseFiniteElectricalNumber(value);
  return number != null && number >= 1 && number <= 100 ? number / 100 : null;
}

List<int> supplyVoltages(String network, int phases) {
  final values = switch (network) {
    '127/220 V' => <int>[127, 220],
    '220/380 V' => <int>[220, 380],
    _ => <int>[],
  };
  if (phases < 1 || phases > 3) return const [];
  return phases == 1 ? values.take(1).toList() : values;
}

/// Preserve the original feeder factor, and signal an out-of-table demand.
ConductorChoice? feederForDemand(double current) {
  if (!current.isFinite || current <= 0) return null;
  for (final choice in electricalConductorChoices(LoadType.equipment)) {
    if (current / .65 <= choice.capacity) return choice;
  }
  return null;
}

bool isInductiveElectricalLoad(String name) {
  final normalized = normalizeElectricalName(name);
  return normalized.contains('motor') ||
      normalized.contains('bomba') ||
      normalized.contains('compressor') ||
      normalized.contains('ar-condicionado') ||
      normalized.contains('geladeira') ||
      normalized.contains('freezer') ||
      normalized.contains('maquina') ||
      normalized.contains('micro-ondas') ||
      normalized.contains('microondas') ||
      normalized.contains('transformador') ||
      normalized.contains('driver') ||
      normalized.contains('fonte');
}

/// NBR 5410 table 36, reference method B1, copper/PVC 70 °C, two loaded
/// conductors. The values are Iz before applying Fg and Ft.
const nbr5410B1PvcTwoLoaded = <ConductorChoice>[
  ConductorChoice(1.5, 17.5),
  ConductorChoice(2.5, 24),
  ConductorChoice(4, 32),
  ConductorChoice(6, 41),
  ConductorChoice(10, 57),
  ConductorChoice(16, 76),
  ConductorChoice(25, 101),
  ConductorChoice(35, 125),
  ConductorChoice(50, 151),
  ConductorChoice(70, 192),
  ConductorChoice(95, 232),
];

List<ConductorChoice> electricalConductorChoices(LoadType type) =>
    type == LoadType.lighting
    ? nbr5410B1PvcTwoLoaded
    : nbr5410B1PvcTwoLoaded.skip(1).toList();

double minimumElectricalSection(LoadType type) =>
    type == LoadType.lighting ? 1.5 : 2.5;

int minimumElectricalBreaker(LoadType type) => switch (type) {
  LoadType.lighting => 10,
  LoadType.outlet => 16,
  _ => 6,
};

const commercialElectricalBreakers = [
  6,
  10,
  16,
  20,
  25,
  32,
  40,
  50,
  63,
  80,
  100,
  125,
  160,
  200,
  250,
];

int nextCommercialElectricalBreakerAbove(double current) =>
    commercialElectricalBreakers.firstWhere(
      (value) => value > current + .001,
      orElse: () => commercialElectricalBreakers.last,
    );

int? pickCommercialElectricalBreaker(
  double current,
  double correctedCapacity, {
  required int minimum,
  bool nextAboveCurrent = false,
}) {
  if (!current.isFinite ||
      current < 0 ||
      !correctedCapacity.isFinite ||
      correctedCapacity <= 0) {
    return null;
  }
  final lowerBound = nextAboveCurrent
      ? math.max(minimum, nextCommercialElectricalBreakerAbove(current))
      : math.max(minimum, current);
  for (final breaker in commercialElectricalBreakers) {
    if (breaker >= lowerBound &&
        breaker >= current &&
        breaker <= correctedCapacity) {
      return breaker;
    }
  }
  return null;
}

ProtectionChoice selectProtectionFor(
  LoadItem load,
  double designCurrent,
  double groupingFactor, {
  double temperatureFactor = 1.0,
}) {
  if (!designCurrent.isFinite ||
      designCurrent < 0 ||
      !groupingFactor.isFinite ||
      groupingFactor <= 0 ||
      groupingFactor > 1 ||
      !temperatureFactor.isFinite ||
      temperatureFactor <= 0 ||
      !(groupingFactor * temperatureFactor).isFinite) {
    return ProtectionChoice(
      conductor: electricalConductorChoices(load.type).first,
      breaker: 0,
      valid: false,
    );
  }
  final minimumSection = minimumElectricalSection(load.type);
  final minimumBreaker = minimumElectricalBreaker(load.type);
  final dedicatedResistive =
      (load.type == LoadType.specific || load.type == LoadType.tue) &&
      !isInductiveElectricalLoad(load.name);
  final fictitiousCurrent =
      designCurrent / (groupingFactor * temperatureFactor);
  for (final conductor in electricalConductorChoices(load.type)) {
    if (conductor.section < minimumSection) continue;
    final correctedCapacity =
        conductor.capacity * groupingFactor * temperatureFactor;
    final breaker = pickCommercialElectricalBreaker(
      designCurrent,
      correctedCapacity,
      minimum: minimumBreaker,
      nextAboveCurrent: dedicatedResistive,
    );
    if (breaker != null &&
        designCurrent <= breaker &&
        breaker <= correctedCapacity &&
        fictitiousCurrent <= conductor.capacity) {
      return ProtectionChoice(
        conductor: conductor,
        breaker: breaker,
        valid: true,
      );
    }
  }
  final fallback = electricalConductorChoices(load.type).last;
  return ProtectionChoice(conductor: fallback, breaker: 0, valid: false);
}

class SymptomGuide {
  const SymptomGuide({
    required this.icon,
    required this.title,
    required this.hint,
    required this.description,
    required this.causes,
    required this.checks,
    required this.nextStep,
  });
  final IconData icon;
  final String title;
  final String hint;
  final String description;
  final List<String> causes;
  final List<String> checks;
  final String nextStep;
}

const symptomGuides = <SymptomGuide>[
  SymptomGuide(
    icon: Icons.power_off_rounded,
    title: 'Sem energia',
    hint: 'A instalação inteira está desligada.',
    description:
        'Comece pela origem: fornecimento, medição e disjuntor geral. Só avance para o quadro interno depois de confirmar que há tensão na entrada.',
    causes: [
      'Falta de fornecimento',
      'Disjuntor geral desligado',
      'Conexão solta ou aquecida',
    ],
    checks: [
      'Verifique se os vizinhos também estão sem energia.',
      'Observe o disjuntor geral sem tocar em partes expostas.',
      'Confirme a tensão apenas com instrumento adequado.',
    ],
    nextStep:
        'Se houver cheiro de queimado, aquecimento ou ruído, desligue a alimentação e chame um profissional.',
  ),
  SymptomGuide(
    icon: Icons.cable_rounded,
    title: 'Tomada sem tensão',
    hint: 'Uma tomada ou um cômodo não funciona.',
    description:
        'Isole o circuito afetado e compare com outras tomadas. O defeito pode estar no disjuntor, em uma conexão de passagem ou no próprio ponto.',
    causes: [
      'Disjuntor do circuito desligado',
      'Emenda ou borne frouxo',
      'Tomada danificada',
    ],
    checks: [
      'Teste outro equipamento conhecido como bom.',
      'Confira se o DR desarmou.',
      'Não abra tomadas energizadas.',
    ],
    nextStep:
        'Persistindo o defeito, identifique o circuito no quadro e faça a inspeção com a instalação desenergizada.',
  ),
  SymptomGuide(
    icon: Icons.flash_on_rounded,
    title: 'Disjuntor desarma',
    hint: 'O circuito cai ao ligar uma carga.',
    description:
        'O desarme pode ser proteção normal contra sobrecarga ou curto-circuito. Não aumente o disjuntor sem verificar o cabo e a causa.',
    causes: [
      'Sobrecarga',
      'Curto-circuito',
      'Disjuntor com defeito',
      'Cabo subdimensionado',
    ],
    checks: [
      'Desligue as cargas e religue uma por vez.',
      'Observe se o desarme é imediato ou após aquecimento.',
      'Procure sinais de tomada ou plugue aquecido.',
    ],
    nextStep:
        'Se desarmar mesmo sem carga, mantenha desligado e solicite diagnóstico profissional.',
  ),
  SymptomGuide(
    icon: Icons.warning_amber_rounded,
    title: 'Choque ou fuga',
    hint: 'Há choque, fuga ou DR desarmando.',
    description:
        'Choque elétrico não é comportamento normal. O circuito pode estar sem aterramento, com isolamento comprometido ou com ligação incorreta.',
    causes: [
      'Aterramento ausente',
      'Isolação danificada',
      'Umidade',
      'Neutro e proteção misturados',
    ],
    checks: [
      'Não continue usando o equipamento que causa o choque.',
      'Desligue o circuito se for seguro fazê-lo.',
      'Verifique se o DR está instalado e testado.',
    ],
    nextStep: 'Solicite avaliação imediata de um eletricista habilitado.',
  ),
  SymptomGuide(
    icon: Icons.trending_down_rounded,
    title: 'Oscilação ou queda',
    hint: 'Luzes variam ou equipamentos reiniciam.',
    description:
        'Oscilações podem vir de queda de tensão no circuito, mau contato, desequilíbrio de fases ou problema no fornecimento.',
    causes: [
      'Condutor longo ou fino',
      'Mau contato',
      'Carga de partida elevada',
      'Problema da concessionária',
    ],
    checks: [
      'Observe se ocorre ao ligar chuveiro, motor ou ar-condicionado.',
      'Identifique se afeta toda a casa ou só um circuito.',
      'Registre horário e condição do sintoma.',
    ],
    nextStep:
        'Meça tensão sob carga e compare com os limites do projeto; não faça pontes improvisadas.',
  ),
  SymptomGuide(
    icon: Icons.whatshot_rounded,
    title: 'Sobrecarga',
    hint: 'Cabo, tomada ou quadro aquecendo.',
    description:
        'Aquecimento indica que a corrente, a conexão ou a proteção precisa ser investigada. O disjuntor deve proteger o condutor.',
    causes: [
      'Muitas cargas no mesmo circuito',
      'Borne frouxo',
      'Seção inadequada',
      'Ventilação ruim no quadro',
    ],
    checks: [
      'Desligue cargas de alta potência.',
      'Não use adaptadores ou benjamins aquecidos.',
      'Observe o ponto mais quente sem encostar.',
    ],
    nextStep:
        'Interrompa o uso se houver derretimento, fumaça ou cheiro forte e procure atendimento técnico.',
  ),
  SymptomGuide(
    icon: Icons.dashboard_customize_rounded,
    title: 'Problema no quadro',
    hint: 'Ruído, cheiro, aquecimento ou identificação confusa.',
    description:
        'O quadro precisa manter separação, aperto, identificação e proteção compatíveis com o projeto. Intervenções no quadro exigem qualificação.',
    causes: [
      'Barramento mal organizado',
      'Aperto inadequado',
      'Disjuntor incompatível',
      'Falta de identificação',
    ],
    checks: [
      'Mantenha a tampa fechada.',
      'Fotografe a identificação sem desmontar.',
      'Observe se há sinais visíveis de aquecimento.',
    ],
    nextStep:
        'Desenergize somente se isso puder ser feito com segurança e encaminhe o quadro para revisão.',
  ),
];

class PracticalCase {
  const PracticalCase({
    required this.icon,
    required this.title,
    required this.scene,
    required this.cause,
    required this.solution,
    required this.warning,
  });
  final IconData icon;
  final String title;
  final String scene;
  final String cause;
  final String solution;
  final String warning;
}

const practicalCases = <PracticalCase>[
  PracticalCase(
    icon: Icons.flash_on_rounded,
    title: 'Chuveiro desarma depois de alguns minutos',
    scene:
        'O disjuntor não cai na hora, mas desarma durante o banho ou quando a temperatura está alta.',
    cause:
        'Pode haver sobrecarga, conexão aquecendo, seção inadequada ou disjuntor incompatível com o condutor.',
    solution:
        'Desligue o circuito, registre potência e tensão do chuveiro e faça a conferência de cabo, disjuntor, aperto e queda de tensão. A solução correta pode ser refazer o circuito dedicado, e não simplesmente aumentar o disjuntor.',
    warning:
        'Nunca substitua o disjuntor por outro maior sem verificar a capacidade do cabo.',
  ),
  PracticalCase(
    icon: Icons.whatshot_rounded,
    title: 'Tomada escurecida e plugue quente',
    scene:
        'A tomada funciona, mas a face está escura, frouxa ou quente ao usar forno, air fryer ou extensão.',
    cause:
        'Contato ruim, tomada de baixa qualidade, adaptador sobrecarregado ou corrente acima do previsto para o ponto.',
    solution:
        'Interrompa o uso, desligue o circuito e substitua o conjunto danificado. Para cargas elevadas, dimensione ponto e circuito próprios, com conexão firme e componente compatível.',
    warning:
        'Derretimento, fumaça ou cheiro forte indicam risco de incêndio: mantenha o circuito desligado.',
  ),
  PracticalCase(
    icon: Icons.health_and_safety_rounded,
    title: 'IDR/DR desarma quando chove',
    scene: 'O DR cai em dias úmidos ou depois de lavar uma área externa.',
    cause:
        'Umidade em caixa, luminária, tomada ou equipamento; também pode existir isolamento degradado ou fuga acumulada.',
    solution:
        'Isole os circuitos e equipamentos por etapas, mantendo o DR como proteção. A localização da fuga deve ser confirmada com teste de isolamento e inspeção de caixas, eletrodutos e pontos externos.',
    warning:
        'Não faça ponte no DR e não mantenha o dispositivo travado para evitar o desarme.',
  ),
  PracticalCase(
    icon: Icons.lightbulb_outline_rounded,
    title: 'Luzes piscam quando uma carga liga',
    scene:
        'A iluminação cai ou pisca quando motor, bomba, compressor ou ar-condicionado entra em funcionamento.',
    cause:
        'Queda de tensão, circuito compartilhado indevidamente, conexão frouxa ou corrente de partida elevada.',
    solution:
        'Meça a tensão sem carga e sob carga, revise conexões e avalie circuito separado, seção, comprimento e partida do equipamento.',
    warning:
        'Se o sintoma ocorrer em toda a instalação, inclua a entrada, o neutro e o fornecimento na investigação.',
  ),
  PracticalCase(
    icon: Icons.cable_rounded,
    title: 'Cabo aquecendo dentro do quadro',
    scene:
        'O isolamento amolece, há mudança de cor no borne ou o quadro apresenta cheiro de plástico quente.',
    cause:
        'Aperto inadequado, terminal mal prensado, agrupamento excessivo, condutor subdimensionado ou disjuntor que não protege o cabo.',
    solution:
        'Desenergize com segurança, substitua partes danificadas e refaça a análise da conexão e da capacidade de condução. Use terminal adequado ao condutor flexível.',
    warning:
        'Não cubra a região com fita para esconder aquecimento; a causa precisa ser eliminada.',
  ),
  PracticalCase(
    icon: Icons.flash_on_rounded,
    title: 'DPS instalado, mas proteção não atua',
    scene:
        'Existe DPS no quadro, porém não há condutor de proteção bem conectado ou a indicação do dispositivo está comprometida.',
    cause:
        'DPS depende de ligação correta, caminho curto e coordenação com o sistema de aterramento e proteção.',
    solution:
        'Confira esquema, comprimento dos condutores, proteção de retaguarda, estado do indicador e continuidade do PE. A especificação deve considerar a rede real.',
    warning:
        'DPS não substitui aterramento, DR ou disjuntor. Cada dispositivo tem uma função diferente.',
  ),
  PracticalCase(
    icon: Icons.link_rounded,
    title: 'Conector de emenda derreteu',
    scene:
        'Uma emenda com conector ou borne apresentou escurecimento, deformação ou soltura.',
    cause:
        'Conector incompatível com seção, corrente ou tipo de cabo; condutor mal inserido; mistura de materiais ou vibração.',
    solution:
        'Substitua o componente por modelo certificado e compatível, refaça o comprimento desencapado e confirme o aperto conforme fabricante.',
    warning:
        'Não reutilize conector que sofreu aquecimento e não esconda emenda fora de caixa acessível.',
  ),
  PracticalCase(
    icon: Icons.dashboard_customize_rounded,
    title: 'QDC sem identificação',
    scene: 'Ninguém sabe qual disjuntor desliga cada cômodo ou equipamento.',
    cause:
        'Quadro alterado sem atualização do diagrama e circuitos sem etiquetas permanentes.',
    solution:
        'Com a instalação segura, identifique cada saída, atualize o esquema, marque cabos com anilhas e deixe reserva documentada para futuras alterações.',
    warning:
        'Identificação não é decoração: reduz erro em manutenção e evita desligamento do circuito errado.',
  ),
];

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _Start());
}

class _Start extends StatefulWidget {
  const _Start();
  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  late Future<ClientBook> source = ClientBook.open(const DeviceStore());
  @override
  Widget build(BuildContext context) => FutureBuilder<ClientBook>(
    future: source,
    builder: (ctx, result) {
      if (result.hasData) return EletroDimensionaApp(book: result.requireData);
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: navy,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: result.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'Não foi possível abrir os dados locais. Nenhum cadastro foi substituído. Confira o armazenamento do dispositivo e tente novamente.',
                          style: TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: () => setState(
                            () => source = ClientBook.open(const DeviceStore()),
                          ),
                          child: const Text('Tentar novamente'),
                        ),
                      ],
                    )
                  : const CircularProgressIndicator(color: yellow),
            ),
          ),
        ),
      );
    },
  );
}

class EletroDimensionaApp extends StatefulWidget {
  const EletroDimensionaApp({
    super.key,
    this.book,
    this.splashDuration = const Duration(milliseconds: 2200),
  });

  final ClientBook? book;
  final Duration splashDuration;

  @override
  State<EletroDimensionaApp> createState() => _EletroDimensionaAppState();
}

class _EletroDimensionaAppState extends State<EletroDimensionaApp> {
  bool _showStartup = true;

  @override
  void initState() {
    super.initState();
    if (widget.splashDuration == Duration.zero) {
      _showStartup = false;
      return;
    }
    Future<void>.delayed(widget.splashDuration, () {
      if (mounted) setState(() => _showStartup = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: blue);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EletroDimensiona',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: scheme.copyWith(
          primary: blue,
          surface: pale,
          onSurface: ink,
        ),
        scaffoldBackgroundColor: pale,
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 13,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: line),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: blue, width: 1.5),
          ),
        ),
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        child: _showStartup
            ? const StartupSplash(key: ValueKey('startup-splash'))
            : HomePage(key: const ValueKey('app-home'), book: widget.book),
      ),
    );
  }
}

class StartupSplash extends StatelessWidget {
  const StartupSplash({super.key});

  @override
  Widget build(BuildContext context) {
    final logoSize = math.min(MediaQuery.sizeOf(context).width * .42, 168.0);
    return Scaffold(
      backgroundColor: navy,
      body: Stack(
        children: [
          const Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _SplashGridPainter()),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 26),
              child: Column(
                children: [
                  const Spacer(flex: 3),
                  TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 760),
                    curve: Curves.easeOutBack,
                    tween: Tween(begin: .76, end: 1),
                    builder: (context, value, child) => Transform.scale(
                      scale: value,
                      child: Opacity(opacity: value.clamp(.0, 1), child: child),
                    ),
                    child: EletroLogo(size: logoSize),
                  ),
                  const SizedBox(height: 25),
                  const Text(
                    'EletroDimensiona',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.5,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Projeto elétrico na palma da mão',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const Spacer(flex: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF16365E).withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFF31547C)),
                    ),
                    child: const Column(
                      children: [
                        Text(
                          'App desenvolvido por Marcelo Veras',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        SizedBox(height: 7),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.camera_alt_outlined,
                              color: yellow,
                              size: 17,
                            ),
                            SizedBox(width: 7),
                            Text(
                              '@marceloseletrica',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EletroLogo extends StatelessWidget {
  const EletroLogo({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Logo EletroDimensiona',
    image: true,
    child: SizedBox(
      key: const ValueKey('startup-logo'),
      width: size,
      height: size,
      child: CustomPaint(painter: _EletroLogoPainter()),
    ),
  );
}

class _SplashGridPainter extends CustomPainter {
  const _SplashGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7190B8).withValues(alpha: .12)
      ..strokeWidth = 1;
    for (var x = -size.height; x < size.width + size.height; x += 28) {
      canvas.drawLine(
        Offset(x, 0),
        Offset(x + size.height, size.height),
        paint,
      );
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SplashGridPainter oldDelegate) => false;
}

class _EletroLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / 108;
    final dx = (size.width - 108 * scale) / 2;
    final dy = (size.height - 108 * scale) / 2;
    canvas
      ..save()
      ..translate(dx, dy)
      ..scale(scale);

    void rounded(Rect rect, double radius, Color color) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(radius)),
        Paint()..color = color,
      );
    }

    final panelShadow = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(4, 4, 100, 100),
          const Radius.circular(14),
        ),
      );
    canvas.drawShadow(
      panelShadow,
      Colors.black.withValues(alpha: .35),
      8,
      false,
    );
    rounded(const Rect.fromLTWH(4, 4, 100, 100), 14, navy);
    rounded(const Rect.fromLTWH(19, 22, 70, 68), 6, const Color(0xFFD7DADF));
    rounded(const Rect.fromLTWH(22, 28, 64, 57), 3, const Color(0xFFEEF1F3));

    final linePaint = Paint()
      ..color = const Color(0xFF737B83)
      ..strokeWidth = 3;
    canvas
      ..drawLine(const Offset(28, 44), const Offset(80, 44), linePaint)
      ..drawLine(const Offset(28, 68), const Offset(80, 68), linePaint);

    for (var i = 0; i < 4; i++) {
      final x = 31.0 + i * 12;
      rounded(Rect.fromLTWH(x, 33, 9, 10), 1, const Color(0xFF1565C0));
      rounded(Rect.fromLTWH(x, 48, 9, 19), 1, Colors.white);
    }
    rounded(const Rect.fromLTWH(44, 72, 8, 9), 1, green);
    rounded(const Rect.fromLTWH(56, 72, 8, 9), 1, green);
    canvas
      ..drawRect(
        const Rect.fromLTWH(25, 34, 3, 42),
        Paint()..color = const Color(0xFFE21C2C),
      )
      ..drawRect(const Rect.fromLTWH(80, 34, 3, 42), Paint()..color = blue);

    final bolt = Path()
      ..moveTo(63, 8)
      ..lineTo(42, 49)
      ..lineTo(55, 49)
      ..lineTo(47, 99)
      ..lineTo(78, 52)
      ..lineTo(64, 52)
      ..close();
    canvas.drawShadow(bolt, Colors.black.withValues(alpha: .45), 3, false);
    canvas.drawPath(bolt, Paint()..color = yellow);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _EletroLogoPainter oldDelegate) => false;
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.book});
  final ClientBook? book;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _qdcDesign = QdcDesign();
  late final ClientBook _book;
  int _conductors = 3;
  void _refreshClients() {
    if (mounted) setState(() {});
  }

  void _go(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    _tabController.animateTo(index);
  }

  final _projectController = TextEditingController(text: 'Minha instalação');
  final _loadNameController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  final _powerController = TextEditingController(text: '100');
  final _lengthController = TextEditingController();
  final _powerFactorController = TextEditingController(text: '95');
  final _demandFactorController = TextEditingController(text: '100');
  final _feederLengthController = TextEditingController();

  String _network = '127/220 V';
  String _place = 'Residencial';
  String _qdcSize = '12 módulos';
  int _phases = 2;
  int _voltage = 127;
  int _groupingCircuits = 1;
  bool _applyGrouping = true;
  LoadType _loadType = LoadType.lighting;
  List<LoadItem> _loads = [];

  Calculation? _calculation;

  @override
  void initState() {
    super.initState();
    _book = widget.book ?? ClientBook();
    _book.addListener(_refreshClients);
    _tabController = TabController(length: 6, vsync: this);
    _loads = _presetLoads('Casa');
    _qdcDesign.seed(_loads.map((load) => load.name).toList());
    _calculate();
    if (_qdcModules > 12) {
      _qdcSize = '24 módulos';
    }
    _qdcDesign.addListener(_qdcChanged);
  }

  @override
  void dispose() {
    _qdcDesign.removeListener(_qdcChanged);
    _qdcDesign.dispose();
    _book.removeListener(_refreshClients);
    if (widget.book == null) _book.dispose();
    _tabController.dispose();
    _projectController.dispose();
    _loadNameController.dispose();
    _quantityController.dispose();
    _powerController.dispose();
    _lengthController.dispose();
    _powerFactorController.dispose();
    _demandFactorController.dispose();
    _feederLengthController.dispose();

    super.dispose();
  }

  List<int> get _availableVoltages => supplyVoltages(_network, _phases);

  double _number(String value, [double fallback = 0]) =>
      parseFiniteElectricalNumber(value) ?? fallback;
  int _integer(String value, [int fallback = 1]) =>
      int.tryParse(value.trim()) ?? fallback;

  String _normalized(String value) => normalizeElectricalName(value);

  double _suggestedPowerFactor(LoadType type) => switch (type) {
    LoadType.specific || LoadType.tue => 1.0,
    LoadType.equipment => .85,
    LoadType.lighting || LoadType.outlet => .95,
  };

  String _groupingLabel(int circuits) => circuits >= 4
      ? '4 circuitos'
      : '$circuits circuito${circuits == 1 ? '' : 's'}';

  double _groupingFactor(LoadItem load) {
    if (!load.applyGrouping) return 1.0;
    return switch (load.groupingCircuits) {
      1 => 1.0,
      2 => .80,
      3 => .70,
      _ => .65,
    };
  }

  String _groupingDescription(LoadItem load) => !load.applyGrouping
      ? 'Conduíte exclusivo neste trecho (Fg = 1,00)'
      : '${_groupingLabel(load.groupingCircuits)} no mesmo eletroduto (Fg = ${_groupingFactor(load).toStringAsFixed(2)})';

  bool _isInductiveLike(String name) => isInductiveElectricalLoad(name);

  String _curveFor(LoadItem load) {
    final name = _normalized(load.name);
    return (load.type == LoadType.lighting ||
                load.type == LoadType.specific ||
                load.type == LoadType.tue) &&
            !_isInductiveLike(name)
        ? 'B'
        : 'C';
  }

  // Reference condition: 30 °C. Change this constant when the installation
  // environment requires a different temperature correction table.
  static const _temperatureFactor = 1.0;
  static const _copperResistivity = .0175;
  String _sectionLabel(double value) => value == value.roundToDouble()
      ? value.toStringAsFixed(0)
      : value.toStringAsFixed(1);

  void _changeNetwork(String? value) {
    if (value == null) return;
    setState(() {
      _network = value;
      _calculation = null;
      if (!_availableVoltages.contains(_voltage)) {
        _voltage = _availableVoltages.first;
      }
    });
  }

  void _changeLoadType(LoadType? value) {
    if (value == null) return;
    setState(() {
      _loadType = value;
      _powerFactorController.text = (_suggestedPowerFactor(value) * 100)
          .toStringAsFixed(0);
    });
  }

  void _addLoad() {
    final name = _loadNameController.text.trim();
    final quantity = _integer(_quantityController.text, 0);
    final power = _number(_powerController.text);
    final length = _lengthController.text.trim().isEmpty
        ? 0.0
        : _number(_lengthController.text, -1);
    final powerFactor = parseElectricalPercentage(_powerFactorController.text);
    if (name.isEmpty ||
        quantity < 1 ||
        power <= 0 ||
        length < 0 ||
        powerFactor == null ||
        !(power * quantity).isFinite) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Informe nome, quantidade e potência válidos e FP entre 1% e 100%. O comprimento é opcional e não pode ser negativo.',
          ),
        ),
      );
      return;
    }
    setState(() {
      _loads = [
        ..._loads,
        LoadItem(
          type: _loadType,
          name: name,
          quantity: quantity,
          power: power,
          voltage: _voltage,
          length: length,
          powerFactor: powerFactor,
          groupingCircuits: _groupingCircuits,
          applyGrouping: _applyGrouping,
        ),
      ];
      _loadNameController.clear();
      _quantityController.text = '1';
      _powerController.text = '100';
      _lengthController.clear();
      _calculation = null;
    });
  }

  void _removeLoad(int index) {
    setState(() {
      _loads = [..._loads]..removeAt(index);
      _calculation = null;
    });
  }

  Future<void> _editLoad(int index) async {
    if (index < 0 || index >= _loads.length) return;
    final original = _loads[index];
    final nameController = TextEditingController(text: original.name);
    final quantityController = TextEditingController(
      text: original.quantity.toString(),
    );
    final powerController = TextEditingController(
      text: original.power.toString(),
    );
    final lengthController = TextEditingController(
      text: original.length > 0 ? original.length.toString() : '',
    );
    final powerFactorController = TextEditingController(
      text: (original.powerFactor * 100).toString(),
    );
    var type = original.type;
    var voltage = original.voltage;
    final voltageOptions = _availableVoltages;
    if (!voltageOptions.contains(voltage)) voltage = voltageOptions.first;
    var groupingCircuits = original.groupingCircuits;
    var applyGrouping = original.applyGrouping;
    String? error;

    final route = DialogRoute<LoadItem>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, dialogSetState) => AlertDialog(
          title: Text('Editar circuito Q${index + 1}'),
          content: SizedBox(
            width: math.min(560, MediaQuery.of(context).size.width * .9),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(
                    nameController,
                    'Nome do circuito',
                    Icons.label_outline_rounded,
                  ),
                  const SizedBox(height: 10),
                  _dropdown<LoadType>(
                    'Tipo de carga',
                    type,
                    LoadType.values,
                    (value) => dialogSetState(() => type = value ?? type),
                    loadTypeLabel,
                  ),
                  const SizedBox(height: 10),
                  _field(
                    quantityController,
                    'Quantidade',
                    Icons.format_list_numbered_rounded,
                    keyboard: TextInputType.number,
                  ),
                  const SizedBox(height: 10),
                  _field(
                    powerController,
                    'Potência por unidade (W)',
                    Icons.bolt_rounded,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dropdown<int>(
                    'Tensão',
                    voltage,
                    voltageOptions,
                    (value) => dialogSetState(() => voltage = value ?? voltage),
                    (value) => '$value V',
                  ),
                  const SizedBox(height: 10),
                  _field(
                    lengthController,
                    'Comprimento do circuito (m) — opcional',
                    Icons.straighten_rounded,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _field(
                    powerFactorController,
                    'Fator de potência (%)',
                    Icons.speed_rounded,
                    keyboard: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _dropdown<int>(
                    'Circuitos no mesmo eletroduto',
                    groupingCircuits,
                    [1, 2, 3, 4],
                    (value) => dialogSetState(
                      () => groupingCircuits = value ?? groupingCircuits,
                    ),
                    _groupingLabel,
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    value: applyGrouping,
                    onChanged: (value) =>
                        dialogSetState(() => applyGrouping = value),
                    title: const Text('Aplicar fator Fg neste trecho'),
                    subtitle: Text(
                      applyGrouping
                          ? 'Fg = ${switch (groupingCircuits) {
                              1 => '1,00',
                              2 => '0,80',
                              3 => '0,70',
                              _ => '0,65',
                            }}'
                          : 'Conduíte exclusivo: Fg = 1,00',
                    ),
                  ),
                  if (error != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        error!,
                        style: const TextStyle(
                          color: Color(0xFFB42318),
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final name = nameController.text.trim();
                final quantity = _integer(quantityController.text, 0);
                final power = _number(powerController.text);
                final length = lengthController.text.trim().isEmpty
                    ? 0.0
                    : _number(lengthController.text, -1);
                final powerFactor = parseElectricalPercentage(
                  powerFactorController.text,
                );
                if (name.isEmpty ||
                    quantity < 1 ||
                    power <= 0 ||
                    !(power * quantity).isFinite) {
                  dialogSetState(
                    () => error = 'Preencha nome, quantidade e potência.',
                  );
                  return;
                }
                if (length < 0 || powerFactor == null) {
                  dialogSetState(
                    () => error =
                        'Comprimento deve ser positivo e FP deve ficar entre 1% e 100%.',
                  );
                  return;
                }
                Navigator.pop(
                  dialogContext,
                  LoadItem(
                    type: type,
                    name: name,
                    quantity: quantity,
                    power: power,
                    voltage: voltage,
                    length: length,
                    powerFactor: powerFactor,
                    groupingCircuits: groupingCircuits,
                    applyGrouping: applyGrouping,
                  ),
                );
              },
              child: const Text('Salvar alterações'),
            ),
          ],
        ),
      ),
    );
    final edited = await Navigator.of(context).push(route);
    // The popped future resolves before the closing animation removes fields.
    await route.completed;
    nameController.dispose();
    quantityController.dispose();
    powerController.dispose();
    lengthController.dispose();
    powerFactorController.dispose();
    if (!mounted || edited == null) return;
    setState(() {
      _loads = [..._loads]..[index] = edited;
      _calculation = null;
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Circuito atualizado.')));
  }

  List<LoadItem> _presetLoads(String preset) {
    switch (preset) {
      case 'Suíte':
        return [
          const LoadItem(
            type: LoadType.lighting,
            name: 'Iluminação',
            quantity: 1,
            power: 160,
            voltage: 127,
            length: 12,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.outlet,
            name: 'Tomadas do quarto',
            quantity: 4,
            power: 100,
            voltage: 127,
            length: 14,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.equipment,
            name: 'Ar-condicionado',
            quantity: 1,
            power: 1200,
            voltage: 220,
            length: 18,
            powerFactor: .85,
          ),
        ];
      case 'Comércio':
        return [
          const LoadItem(
            type: LoadType.lighting,
            name: 'Iluminação LED',
            quantity: 1,
            power: 600,
            voltage: 127,
            length: 22,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.outlet,
            name: 'Tomadas de balcão',
            quantity: 8,
            power: 150,
            voltage: 127,
            length: 20,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.equipment,
            name: 'Expositor refrigerado',
            quantity: 1,
            power: 1800,
            voltage: 220,
            length: 24,
            powerFactor: .85,
          ),
        ];
      case 'Escritório':
        return [
          const LoadItem(
            type: LoadType.lighting,
            name: 'Iluminação',
            quantity: 1,
            power: 400,
            voltage: 127,
            length: 18,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.outlet,
            name: 'Tomadas de trabalho',
            quantity: 8,
            power: 180,
            voltage: 127,
            length: 16,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.equipment,
            name: 'Ar-condicionado',
            quantity: 1,
            power: 1500,
            voltage: 220,
            length: 25,
            powerFactor: .85,
          ),
        ];
      case 'Casa':
      default:
        return [
          const LoadItem(
            type: LoadType.lighting,
            name: 'Iluminação',
            quantity: 1,
            power: 500,
            voltage: 127,
            length: 18,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.outlet,
            name: 'Tomadas gerais',
            quantity: 8,
            power: 100,
            voltage: 127,
            length: 16,
            powerFactor: .95,
          ),
          const LoadItem(
            type: LoadType.specific,
            name: 'Chuveiro elétrico',
            quantity: 1,
            power: 5500,
            voltage: 220,
            length: 22,
            powerFactor: 1.00,
          ),
          const LoadItem(
            type: LoadType.equipment,
            name: 'Ar-condicionado',
            quantity: 1,
            power: 1200,
            voltage: 220,
            length: 20,
            powerFactor: .85,
          ),
        ];
    }
  }

  void _applyPreset(String preset) => setState(() {
    _loads = _presetLoads(preset);
    _calculation = null;
  });

  ProtectionChoice _selectProtection(
    LoadItem load,
    double designCurrent,
    double groupingFactor,
  ) => selectProtectionFor(
    load,
    designCurrent,
    groupingFactor,
    temperatureFactor: _temperatureFactor,
  );

  bool _isLineToLine(int voltage) =>
      (_network == '127/220 V' && voltage == 220) ||
      (_network == '220/380 V' && voltage == 380);

  List<int> _bestPhasePair(Map<int, double> phaseLoads) {
    final phases = phaseLoads.keys.toList();
    if (phases.length < 2) return phases.take(1).toList();
    var best = <int>[phases[0], phases[1]];
    var bestLoad = double.infinity;
    for (var i = 0; i < phases.length; i++) {
      for (var j = i + 1; j < phases.length; j++) {
        final load = phaseLoads[phases[i]]! + phaseLoads[phases[j]]!;
        if (load < bestLoad) {
          bestLoad = load;
          best = [phases[i], phases[j]];
        }
      }
    }
    return best;
  }

  void _calculate() {
    if (_loads.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adicione ao menos um circuito para dimensionar.'),
        ),
      );
      return;
    }
    final incompatible = _loads.where(
      (l) => !_availableVoltages.contains(l.voltage),
    );
    if (incompatible.isNotEmpty) {
      setState(() => _calculation = null);
      final load = incompatible.first;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Revise ${load.name} (${load.voltage} V). Com a rede e as fases escolhidas, as tensões disponíveis são ${_availableVoltages.join(' e ')} V.',
          ),
        ),
      );
      return;
    }
    final demandFactor = parseElectricalPercentage(
      _demandFactorController.text,
    );
    final feederLength = _feederLengthController.text.trim().isEmpty
        ? 0.0
        : _number(_feederLengthController.text, -1);
    if (demandFactor == null || feederLength < 0) {
      setState(() => _calculation = null);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Informe demanda entre 1% e 100% e comprimento válido para o alimentador.',
          ),
        ),
      );
      return;
    }
    final rawPhaseLoads = <int, double>{
      for (var i = 1; i <= _phases; i++) i: 0,
    };
    final results = <CircuitResult>[];
    for (var index = 0; index < _loads.length; index++) {
      final load = _loads[index];
      final totalPower = load.power * load.quantity;
      final powerFactor = load.powerFactor.clamp(.01, 1.0).toDouble();
      final current = totalPower / (load.voltage * powerFactor);
      final designCurrent = current;
      final groupingFactor = _groupingFactor(load);
      final fictitiousCurrent =
          designCurrent / (groupingFactor * _temperatureFactor);
      final protection = _selectProtection(load, designCurrent, groupingFactor);
      final conductor = protection.conductor;
      final correctedCapacity =
          conductor.capacity * groupingFactor * _temperatureFactor;
      final lineToLine = _isLineToLine(load.voltage) && _phases > 1;
      final phaseNumbers = lineToLine
          ? _bestPhasePair(rawPhaseLoads)
          : [
              rawPhaseLoads.entries
                  .reduce((a, b) => a.value <= b.value ? a : b)
                  .key,
            ];
      for (final phaseNumber in phaseNumbers) {
        rawPhaseLoads[phaseNumber] = rawPhaseLoads[phaseNumber]! + current;
      }
      final phase = phaseNumbers.length == 2
          ? 'F${phaseNumbers[0]}-F${phaseNumbers[1]}'
          : 'F${phaseNumbers.single}';
      final voltageDropVolts = load.length > 0
          ? designCurrent *
                (2 * load.length * _copperResistivity / conductor.section)
          : null;
      final voltageDropPercent = voltageDropVolts == null
          ? null
          : voltageDropVolts / load.voltage * 100;
      const maxDrop = 4.0;
      final curve = _curveFor(load);
      final kitchenService =
          load.type == LoadType.outlet &&
          _normalized(load.name).contains('cozinha') &&
          (_normalized(load.name).contains('servico') ||
              _normalized(load.name).contains('lavanderia'));
      final exclusiveProtection =
          load.type == LoadType.outlet &&
              load.applyGrouping &&
              groupingFactor <= .70
          ? selectProtectionFor(
              load,
              designCurrent,
              1,
              temperatureFactor: _temperatureFactor,
            )
          : null;
      final tugSplitByGrouping =
          exclusiveProtection != null &&
          exclusiveProtection.valid &&
          exclusiveProtection.conductor.section <= 2.5 &&
          conductor.section > 2.5;
      results.add(
        CircuitResult(
          load: load,
          index: index + 1,
          totalPower: totalPower,
          current: current,
          designCurrent: designCurrent,
          conductor: conductor,
          breaker: protection.breaker,
          poles: lineToLine ? 2 : 1,
          phase: phase,
          needsDr: load.type != LoadType.lighting || totalPower >= 1000,
          breakerCurve: curve,
          groupingFactor: groupingFactor,
          temperatureFactor: _temperatureFactor,
          fictitiousCurrent: fictitiousCurrent,
          voltageDropPercent: voltageDropPercent,
          voltageDropVolts: voltageDropVolts,
          conductorAdequate:
              protection.valid && designCurrent <= correctedCapacity,
          voltageDropAdequate:
              voltageDropPercent == null || voltageDropPercent <= maxDrop,
          highVoltageRecommendation:
              _network == '127/220 V' &&
              load.voltage == 127 &&
              totalPower >= 3000 &&
              (load.type == LoadType.specific || load.type == LoadType.tue) &&
              !_isInductiveLike(load.name) &&
              _availableVoltages.contains(220),
          kitchenServiceWarning: kitchenService,
          protectionValid: protection.valid,
          tugSplitRecommendation: tugSplitByGrouping,
        ),
      );
    }

    final phaseLoads = rawPhaseLoads.map(
      (phase, current) => MapEntry(phase, current * demandFactor),
    );
    final feederCurrent = phaseLoads.values.fold<double>(
      0,
      (max, value) => math.max(max, value).toDouble(),
    );
    final feederConductor = feederForDemand(feederCurrent);
    final feederVoltage = _network == '127/220 V' ? 127 : 220;
    final feederVoltageDropVolts = feederLength > 0 && feederConductor != null
        ? feederCurrent *
              (2 * feederLength * _copperResistivity / feederConductor.section)
        : null;
    final feederVoltageDropPercent = feederVoltageDropVolts == null
        ? null
        : feederVoltageDropVolts / feederVoltage * 100;
    setState(
      () => _calculation = Calculation(
        results,
        phaseLoads,
        demandFactor: demandFactor,
        feederCurrent: feederCurrent,
        feederConductor: feederConductor,
        feederVoltageDropPercent: feederVoltageDropPercent,
        feederVoltageDropVolts: feederVoltageDropVolts,
      ),
    );
    // Only assign a model to initially unspecified circuit pieces. Never
    // overwrite a user's later model selection or move edited components.
    var module = 0;
    var row = 0;
    for (final result in results) {
      if (module + result.poles > railModules) {
        module = 0;
        row++;
      }
      final id = 'circuit-${result.index - 1}';
      if (result.breaker > 0 &&
          _qdcDesign.device(id)?.partId == null &&
          _qdcDesign.device(id) != null) {
        _qdcDesign.replaceDevice(
          id,
          catalogPart(
            'dj-${result.poles}p-${result.breaker}-${result.breakerCurve.toLowerCase()}',
          ),
        );
        _qdcDesign.move(
          id,
          Offset(railStart + module * moduleWidth, 492 + row * 260.0),
        );
      }
      module += result.poles;
    }
  }

  List<MaterialInput> _dimensionerMaterials() {
    final result = <MaterialInput>[];
    for (final circuit in _calculation?.circuits ?? <CircuitResult>[]) {
      if (!circuit.protectionValid) {
        result.add(
          MaterialInput(
            id: 'pendente-${circuit.index}',
            name: 'Q${circuit.index} • Cabo e proteção pendentes de revisão',
            unit: 'circuito',
            quantity: 1,
            pending: true,
          ),
        );
        continue;
      }
      final section = _sectionLabel(circuit.conductor.section);
      final cable = catalogPart('cabo-$section');
      result.add(
        MaterialInput(
          id: cable.id,
          name: cable.name,
          unit: 'm',
          quantity: circuit.load.length * _conductors,
          pending: circuit.load.length <= 0,
          note: circuit.load.length <= 0
              ? 'Comprimento pendente.'
              : 'Percurso × $_conductors condutores; revisar PE, retornos e perdas.',
        ),
      );
      if (circuit.breaker > 0) {
        final breaker = catalogPart(
          'dj-${circuit.poles}p-${circuit.breaker}-${circuit.breakerCurve.toLowerCase()}',
        );
        result.add(
          MaterialInput(
            id: breaker.id,
            name: breaker.name,
            unit: breaker.unit,
            quantity: 1,
            note: 'Circuito calculado; conferir especificação e coordenação.',
          ),
        );
      } else {
        result.add(
          MaterialInput(
            id: 'dj-indisponivel-q${circuit.index}',
            name: 'Disjuntor comercial não atende Q${circuit.index}',
            unit: 'un.',
            quantity: 1,
            pending: true,
            note:
                'Nenhum In comercial coube em Ib ≤ In ≤ Iz·Fg·Ft; revisar método, agrupamento e seção do alimentador.',
          ),
        );
      }
    }
    if (_calculation != null) {
      final drPart = catalogPart(_phases >= 3 ? 'idr-4p' : 'idr-2p');
      result.add(
        MaterialInput(
          id: 'dimensioner-${drPart.id}',
          name: '${drPart.name} (sugestão para circuitos com DR)',
          unit: drPart.unit,
          quantity: _calculation!.circuits.any((c) => c.needsDr) ? 1 : 0,
          pending: !_calculation!.circuits.any((c) => c.needsDr),
          note:
              'Avaliar IDR geral ou por grupo; confirmar esquema, polos, corrente e coordenação com o projeto.',
        ),
      );
      final dps = catalogPart('dps-275');
      result.add(
        MaterialInput(
          id: 'dimensioner-${dps.id}',
          name: '${dps.name} (sugestão)',
          unit: dps.unit,
          quantity: _phases == 1 ? 1 : _phases.toDouble(),
          note:
              'Confirmar classe, Uc, quantidade de polos e esquema de aterramento conforme tensão e concessionária.',
        ),
      );
      result.add(
        MaterialInput(
          id: 'acessorios-circuitos',
          name: 'Terminais e identificação dos circuitos (kit a detalhar)',
          unit: 'kit',
          quantity: _calculation!.circuits.length.toDouble(),
          note:
              'Detalhar composição e preço; não duplicar barras e acessórios já discriminados no QDC.',
        ),
      );
    }
    return result;
  }

  int get _qdcModules => _qdcDesign.devices
      .where((d) => d.modular)
      .fold<int>(0, (n, d) => n + d.poles);

  void _qdcChanged() {
    if (mounted) setState(() {});
  }

  Future<bool> _confirmClear({
    required String title,
    required String message,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB42318),
            ),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _clearDimensioner() async {
    if (_loads.isEmpty && _calculation == null) return;
    final confirmed = await _confirmClear(
      title: 'Apagar dimensionamento?',
      message:
          'Todos os circuitos e resultados desta aba serão removidos. O QDC e os dados do cliente permanecem intactos.',
      confirmLabel: 'Apagar circuitos',
    );
    if (!mounted || !confirmed) return;
    setState(() {
      _loads = [];
      _calculation = null;
      _loadNameController.clear();
      _quantityController.text = '1';
      _powerController.text = '100';
      _lengthController.clear();
      _powerFactorController.text = '95';
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Dimensionamento apagado.')));
  }

  Future<void> _clearQdc() async {
    if (_qdcDesign.devices.isEmpty && _qdcDesign.wires.isEmpty) return;
    final confirmed = await _confirmClear(
      title: 'Apagar montagem do QDC?',
      message:
          'Todas as peças, fios e posições do desenho serão removidos. O Desfazer do QDC poderá recuperar a montagem anterior.',
      confirmLabel: 'Apagar QDC',
    );
    if (!mounted || !confirmed) return;
    _qdcDesign.clearAll();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Montagem do QDC apagada.')));
  }

  void _openBudget([QdcPart? part]) => _go(3);

  void _openReference(bool guide) {
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(guide ? 'Apostila' : 'Verificações')),
          body: guide ? _guideView() : _diagnosticView(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        actions: [
          ValueListenableBuilder<SaveState>(
            valueListenable: _book.state,
            builder: (context, status, _) {
              final issue =
                  status == SaveState.failed || status == SaveState.conflict;
              return TextButton.icon(
                onPressed: () {
                  final msg = switch (status) {
                    SaveState.saving => 'Gravando neste dispositivo…',
                    SaveState.saved =>
                      'Clientes, orçamentos e vistorias salvos neste dispositivo. O dimensionador e o QDC ficam na sessão.',
                    SaveState.failed =>
                      'Não foi possível salvar. Verifique o espaço disponível. Tente novamente antes de fechar.',
                    SaveState.conflict =>
                      'Há dados mais recentes em outra aba. Exporte os PDFs antes de recarregar. Os dados mais recentes foram preservados.',
                  };
                  showDialog<void>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Armazenamento local'),
                      content: Text(msg),
                      actions: [
                        if (status == SaveState.failed)
                          FilledButton(
                            onPressed: () {
                              Navigator.pop(ctx);
                              _book.save();
                            },
                            child: const Text('Tentar salvar'),
                          ),
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Fechar'),
                        ),
                      ],
                    ),
                  );
                },
                style: TextButton.styleFrom(
                  foregroundColor: issue ? yellow : Colors.white70,
                ),
                icon: Icon(
                  issue
                      ? Icons.warning_amber
                      : status == SaveState.saving
                      ? Icons.sync
                      : Icons.check_circle_outline,
                  size: 16,
                ),
                label: Text(
                  issue
                      ? 'Não salvo'
                      : status == SaveState.saving
                      ? 'Salvando'
                      : 'Salvo',
                  style: const TextStyle(fontSize: 12),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Apostila e verificações',
            onSelected: (v) => _openReference(v == 'guide'),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'guide', child: Text('Apostila')),
              PopupMenuItem(value: 'checks', child: Text('Verificações')),
            ],
          ),
        ],
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'EletroDimensiona',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              'MS Elétrica & Tech',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        bottom: TabBar(
          labelStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(fontSize: 11),
          isScrollable: MediaQuery.sizeOf(context).width < 575,
          tabAlignment: MediaQuery.sizeOf(context).width < 575
              ? TabAlignment.start
              : TabAlignment.fill,
          labelPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width < 575
                ? (MediaQuery.sizeOf(context).width - 286).clamp(54, 240) / 12
                : 2,
          ),
          controller: _tabController,
          indicatorColor: yellow,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.tune_rounded), text: 'Dimensionador'),
            Tab(icon: Icon(Icons.dashboard_customize_rounded), text: 'QDC'),
            Tab(icon: Icon(Icons.person_outline), text: 'Clientes'),
            Tab(icon: Icon(Icons.receipt_long_rounded), text: 'Orçamento'),
            Tab(
              key: ValueKey('wallbox'),
              icon: Icon(Icons.ev_station_outlined),
              text: 'Wallbox',
            ),
            Tab(icon: Icon(Icons.menu_book_rounded), text: 'Guia 25'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: TabBarView(
            controller: _tabController,
            children: [
              _dimensionerView(),
              _qdcView(),
              ClientPage(
                book: _book,
                onQuote: _openBudget,
                onWallbox: () => _go(4),
              ),
              BudgetPage(
                key: ObjectKey(_book.quote),
                controller: _book.quote,
                onOpenClient: () => _go(2),
              ),
              WallboxPage(
                key: ObjectKey(_book.visit),
                data: _book.visit,
                quote: _book.quote,
                onClear: _book.clearVisit,
                onChanged: _book.save,
                onClient: () => _go(2),
                onQuote: _openBudget,
              ),
              const ResidentialGuidePage(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dimensionerView() {
    return ListView(
      key: const PageStorageKey('dimensioner-scroll'),
      padding: const EdgeInsets.all(16),
      children: [
        _heroCard(),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const ValueKey('clear-dimensioner'),
            onPressed: _loads.isEmpty && _calculation == null
                ? null
                : _clearDimensioner,
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('Apagar dimensionamento'),
          ),
        ),
        const SizedBox(height: 14),
        _projectCard(),
        const SizedBox(height: 14),
        _presetCard(),
        const SizedBox(height: 14),
        _builderCard(),
        const SizedBox(height: 14),
        _loadsCard(),
        if (_calculation != null) ...[
          _resultsCard(),
          const SizedBox(height: 14),
          _materialsCard(),
          const SizedBox(height: 14),
          _diagramCard(),
        ],
        const SizedBox(height: 24),
        const Text(
          'Pré-dimensionamento educacional. A execução e a conferência final devem ser feitas por profissional habilitado, conforme o projeto e as normas aplicáveis.',
          style: TextStyle(fontSize: 12, color: muted, height: 1.4),
        ),
      ],
    );
  }

  Widget _heroCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [navy, navy2]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'DIMENSIONE COM CLAREZA',
            style: TextStyle(
              color: yellow,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Transforme cargas em uma lista de circuitos pronta para revisar.',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'A corrente considera fator de potência por circuito, balanceamento de fases, agrupamento e queda de tensão.',
            style: TextStyle(color: Colors.white70, height: 1.4),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _darkTag('Condutor'),
              _darkTag('Disjuntor'),
              _darkTag('Fases'),
              _darkTag('Materiais'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _projectCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            '1. Configuração do projeto',
            'Defina o cenário antes de lançar as cargas.',
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _projectController,
            maxLength: 180,
            decoration: const InputDecoration(labelText: 'Nome do projeto'),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 620;
              final width = wide
                  ? (constraints.maxWidth - 24) / 3
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _dropdown<String>(
                      'Rede',
                      _network,
                      ['127/220 V', '220/380 V'],
                      _changeNetwork,
                      (v) => v,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _dropdown<int>(
                      'Fases disponíveis',
                      _phases,
                      [1, 2, 3],
                      (v) => setState(() {
                        _phases = v ?? 2;
                        if (!_availableVoltages.contains(_voltage)) {
                          _voltage = _availableVoltages.first;
                        }
                        _calculation = null;
                      }),
                      (v) => switch (v) {
                        1 => 'Monofásico',
                        2 => 'Bifásico',
                        _ => 'Trifásico',
                      },
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _dropdown<String>(
                      'Uso',
                      _place,
                      ['Residencial', 'Comercial', 'Oficina'],
                      (v) => setState(() => _place = v ?? _place),
                      (v) => v,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          _field(
            _demandFactorController,
            'Fator de demanda do alimentador (%)',
            Icons.assessment_outlined,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            hint: '100 = sem redução; confirme com a norma/concessionária',
          ),
          const SizedBox(height: 12),
          _field(
            _feederLengthController,
            'Comprimento do alimentador geral (m) — opcional',
            Icons.swap_vert_rounded,
            keyboard: const TextInputType.numberWithOptions(decimal: true),
            hint: 'Usado para verificar o limite orientativo de 2%',
          ),
          const SizedBox(height: 8),
          const Text(
            'O alimentador será estimado pela fase mais carregada após este fator. A demanda não substitui o critério da concessionária.',
            style: TextStyle(fontSize: 12, color: muted, height: 1.35),
          ),
          const SizedBox(height: 6),
          const Text(
            'Base térmica: método B1, cobre/PVC, dois condutores carregados e 30 °C. Para outra maneira de instalar, quantidade de condutores ou temperatura, revise a tabela correspondente da NBR 5410.',
            style: TextStyle(fontSize: 12, color: muted, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _presetCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Modelos rápidos',
            'Carregue uma base e personalize os circuitos.',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['Casa', 'Suíte', 'Comércio', 'Escritório']
                .map(
                  (preset) => OutlinedButton.icon(
                    onPressed: () => _applyPreset(preset),
                    icon: Icon(
                      preset == 'Casa'
                          ? Icons.home_rounded
                          : Icons.business_rounded,
                      size: 17,
                    ),
                    label: Text(preset),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _builderCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            '2. Adicionar circuito',
            'Informe o fator de potência e o comprimento apenas quando souber o percurso.',
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth > 620;
              final width = wide
                  ? (constraints.maxWidth - 12) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  SizedBox(
                    width: width,
                    child: _field(
                      _loadNameController,
                      'Nome do circuito',
                      Icons.label_outline_rounded,
                      hint: 'Ex.: Máquina de lavar',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _dropdown<LoadType>(
                      'Tipo de carga',
                      _loadType,
                      LoadType.values,
                      _changeLoadType,
                      loadTypeLabel,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _field(
                      _quantityController,
                      'Quantidade',
                      Icons.format_list_numbered_rounded,
                      keyboard: TextInputType.number,
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _field(
                      _powerController,
                      'Potência por unidade (W)',
                      Icons.bolt_rounded,
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _dropdown<int>(
                      'Tensão',
                      _voltage,
                      _availableVoltages,
                      (v) => setState(() => _voltage = v ?? _voltage),
                      (v) => '$v V',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _field(
                      _lengthController,
                      'Comprimento do circuito (m) — opcional',
                      Icons.straighten_rounded,
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      hint: 'Ex.: 18 (vazio = pendente)',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _field(
                      _powerFactorController,
                      'Fator de potência (%)',
                      Icons.speed_rounded,
                      keyboard: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      hint: 'Ex.: 95 ou 0,95',
                    ),
                  ),
                  SizedBox(
                    width: width,
                    child: _dropdown<int>(
                      'Circuitos no mesmo eletroduto',
                      _groupingCircuits,
                      [1, 2, 3, 4],
                      (value) => setState(
                        () => _groupingCircuits = value ?? _groupingCircuits,
                      ),
                      _groupingLabel,
                    ),
                  ),
                ],
              );
            },
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _applyGrouping,
            onChanged: (value) => setState(() => _applyGrouping = value),
            title: const Text(
              'Aplicar fator Fg neste trecho',
              style: TextStyle(fontWeight: FontWeight.w700, color: ink),
            ),
            subtitle: Text(
              _applyGrouping
                  ? 'Tabela 42: ${_groupingLabel(_groupingCircuits)} > Fg ${switch (_groupingCircuits) {
                      1 => '1,00',
                      2 => '0,80',
                      3 => '0,70',
                      _ => '0,65',
                    }}.'
                  : 'Conduíte exclusivo: Fg = 1,00. Use somente se todo o trecho for exclusivo.',
              style: const TextStyle(fontSize: 12, color: muted),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _loadType == LoadType.specific || _loadType == LoadType.tue
                  ? const Color(0xFFFFF8DD)
                  : const Color(0xFFEAF7F1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _loadType == LoadType.specific || _loadType == LoadType.tue
                      ? Icons.info_outline_rounded
                      : Icons.check_circle_outline_rounded,
                  color:
                      _loadType == LoadType.specific ||
                          _loadType == LoadType.tue
                      ? const Color(0xFF9A6B00)
                      : green,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _loadType == LoadType.specific || _loadType == LoadType.tue
                        ? 'TUE permite registrar cargas dedicadas, como chuveiro, forno ou torneira. Para carga puramente resistiva, o FP usual é 100%; motores exigem avaliação própria.'
                        : 'A corrente usa potência, tensão e fator de potência deste circuito. Comprimento vazio deixa a queda de tensão como pendência.',
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _addLoad,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Adicionar circuito'),
              style: FilledButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadsCard() {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            '3. Circuitos lançados',
            '${_loads.length} circuito(s) no projeto',
          ),
          const SizedBox(height: 12),
          if (_loads.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'Nenhum circuito lançado ainda.',
                  style: TextStyle(color: muted),
                ),
              ),
            )
          else
            ..._loads.asMap().entries.map(
              (entry) => _loadTile(entry.key, entry.value),
            ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _calculate,
              icon: const Icon(Icons.calculate_rounded),
              label: const Text('Dimensionar projeto'),
              style: FilledButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadTile(int index, LoadItem load) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: pale,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
              child: Text(
                'Q${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  load.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                Text(
                  '${loadTypeLabel(load.type)}  •  ${load.quantity} x ${load.power.toStringAsFixed(0)} W  •  ${load.voltage} V',
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                Text(
                  _groupingDescription(load),
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ],
            ),
          ),
          _powerFactorTag(load.powerFactor),
          IconButton(
            key: ValueKey('edit-load-$index'),
            tooltip: 'Editar circuito',
            onPressed: () => _editLoad(index),
            icon: const Icon(Icons.edit_outlined, color: blue),
          ),
          IconButton(
            onPressed: () => _removeLoad(index),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: Color(0xFFB42318),
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultsCard() {
    final calculation = _calculation!;
    final totalPower = calculation.circuits.fold<double>(
      0,
      (sum, item) => sum + item.totalPower,
    );
    final maxPhase = calculation.phaseLoads.values.fold<double>(
      0,
      (sum, item) => sum > item ? sum : item,
    );
    final minPhase = calculation.phaseLoads.values.fold<double>(
      double.infinity,
      (min, item) => min < item ? min : item,
    );
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Resultado do dimensionamento',
            'Revise os critérios antes de executar.',
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _metric(
                'Potência instalada',
                '${totalPower.toStringAsFixed(0)} W',
                Icons.bolt_rounded,
              ),
              _metric(
                'Alimentador (demanda)',
                '${calculation.feederCurrent.toStringAsFixed(1)} A',
                Icons.speed_rounded,
              ),
              _metric(
                'Maior fase',
                '${maxPhase.toStringAsFixed(1)} A',
                Icons.balance_rounded,
              ),
              if (calculation.phaseLoads.length > 1)
                _metric(
                  'Desbalanceamento',
                  '${(maxPhase - minPhase).toStringAsFixed(1)} A',
                  Icons.compare_arrows_rounded,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Distribuição: ${calculation.phaseLoads.entries.map((e) => 'F${e.key} ${e.value.toStringAsFixed(1)} A').join('  •  ')}  •  demanda ${(calculation.demandFactor * 100).toStringAsFixed(0)}%',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 8),
          if (calculation.feederConductor == null)
            const Text(
              'Alimentador fora da faixa da tabela. Revise a demanda e o projeto.',
              style: TextStyle(
                color: Color(0xffb42318),
                fontWeight: FontWeight.w700,
              ),
            )
          else if (calculation.feederVoltageDropPercent != null)
            Text(
              'Alimentador indicativo: ${_sectionLabel(calculation.feederConductor!.section)} mm²  •  queda ${calculation.feederVoltageDropPercent!.toStringAsFixed(1)}% (${calculation.feederVoltageDropVolts!.toStringAsFixed(1)} V) — limite orientativo 2%.',
              style: TextStyle(
                fontSize: 12,
                color: calculation.feederVoltageDropPercent! <= 2
                    ? green
                    : const Color(0xFFB42318),
                fontWeight: FontWeight.w700,
              ),
            ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _openBudget,
              icon: const Icon(Icons.account_balance_rounded),
              label: const Text('Abrir orçamento manual'),
            ),
          ),
          const SizedBox(height: 14),
          ...calculation.circuits.map(_resultTile),
        ],
      ),
    );
  }

  Widget _resultTile(CircuitResult result) {
    final incomplete =
        result.voltageDropPercent == null && result.protectionValid;
    final adequate =
        result.conductorAdequate &&
        result.voltageDropAdequate &&
        result.designCurrent <= result.breaker;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: incomplete
            ? const Color(0xfffff8e5)
            : adequate
            ? const Color(0xFFF1FBF6)
            : const Color(0xFFFFF3F1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: incomplete
              ? const Color(0xffffd572)
              : adequate
              ? const Color(0xFFB7E4CD)
              : const Color(0xFFF2B8B5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Q${result.index}  ${result.load.name}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
              _powerFactorTag(result.load.powerFactor),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _resultPill(
                'Cabo',
                result.protectionValid
                    ? '${_sectionLabel(result.conductor.section)} mm²'
                    : 'Revisar',
              ),
              _resultPill(
                'DJ',
                result.protectionValid
                    ? '${result.breaker} A curva ${result.breakerCurve}'
                    : 'Sem seleção',
              ),
              _resultPill('Polos', '${result.poles}P'),
              _resultPill('Fase', result.phase),
              _resultPill(
                'Projeto',
                '${result.designCurrent.toStringAsFixed(1)} A',
              ),
              _resultPill(
                "I' / Iz",
                "${result.fictitiousCurrent.toStringAsFixed(1)} / ${result.conductor.capacity.toStringAsFixed(1)} A",
              ),
              _resultPill(
                'Fg × Ft',
                '${result.groupingFactor.toStringAsFixed(2)} × ${result.temperatureFactor.toStringAsFixed(2)}',
              ),
              _resultPill(
                'Agrupamento',
                result.load.applyGrouping
                    ? _groupingLabel(result.load.groupingCircuits)
                    : 'Exclusivo',
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${result.totalPower.toStringAsFixed(0)} W em ${result.load.voltage} V  •  ${result.current.toStringAsFixed(1)} A com FP ${(result.load.powerFactor * 100).toStringAsFixed(0)}%  •  ${result.load.length > 0 ? '${result.load.length.toStringAsFixed(0)} m' : 'comprimento pendente'}',
            style: const TextStyle(fontSize: 12, color: muted),
          ),
          if (incomplete)
            const Text(
              'Queda de tensão pendente. Informe o comprimento do circuito.',
              style: TextStyle(color: Color(0xff875300)),
            ),
          if (!result.conductorAdequate)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Text(
                "A tabela não forneceu uma combinação válida de cabo e disjuntor. Revise agrupamento, método e seção.",
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFFB42318),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (result.voltageDropPercent != null && !result.voltageDropAdequate)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                'Queda de tensão ${result.voltageDropPercent!.toStringAsFixed(1)}% (${result.voltageDropVolts!.toStringAsFixed(1)} V): acima do limite de 4% do circuito.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFB42318),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (result.highVoltageRecommendation)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                'Recomendação: cargas térmicas elevadas em 127 V exigem cabos de grande bitola e sobrecarregam uma única fase. Sugere-se a ligação em 220 V (Fase-Fase) para reduzir a corrente nominal e equilibrar o quadro. Para ${result.totalPower.toStringAsFixed(0)} W, são aproximadamente ${(result.totalPower / 127).toStringAsFixed(1)} A em 127 V contra ${(result.totalPower / 220).toStringAsFixed(1)} A em 220 V.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A6200),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (result.kitchenServiceWarning)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Text(
                'Atenção: a NBR 5410 recomenda circuitos terminais independentes para cozinha/copa e área de serviço/lavanderia; evite agrupá-los em um único circuito de TUG.',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A6200),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (result.tugSplitRecommendation)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                'Aviso: Este circuito requer condutor de ${_sectionLabel(result.conductor.section)} mm² devido ao agrupamento no eletroduto. Avalie desmembrar a carga e revisar o agrupamento de cada trecho; recalcule os novos circuitos antes de adotar 2,5 mm².',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF8A6200),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (result.needsDr)
            const Padding(
              padding: EdgeInsets.only(top: 7),
              child: Text(
                'Prever avaliação de DR conforme o ambiente, circuito e projeto.',
                style: TextStyle(
                  fontSize: 12,
                  color: navy2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _materialsCard() {
    final materials = _dimensionerMaterials();
    final totals = <String, double>{};
    for (final m in materials) {
      totals.update(m.name, (n) => n + m.quantity, ifAbsent: () => m.quantity);
    }
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Lista preliminar de materiais',
            'Estimativa do dimensionador. Os materiais não são incluídos no orçamento.',
          ),
          DropdownButtonFormField<int>(
            initialValue: _conductors,
            decoration: const InputDecoration(
              labelText: 'Condutores por percurso',
            ),
            items: [
              for (int i = 1; i <= 5; i++)
                DropdownMenuItem(value: i, child: Text('$i por percurso')),
            ],
            onChanged: (v) {
              if (v != null) setState(() => _conductors = v);
            },
          ),
          const SizedBox(height: 10),
          for (final entry in totals.entries)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.check_circle_outline_rounded,
                color: green,
                size: 20,
              ),
              title: Text(entry.key, style: const TextStyle(fontSize: 13)),
              trailing: Text(
                '${numberPt(entry.value)} ${materials.firstWhere((m) => m.name == entry.key).unit}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
        ],
      ),
    );
  }

  Widget _diagramCard() {
    final calculation = _calculation!;
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _cardTitle(
            'Diagrama funcional',
            'Resumo visual para conferência do quadro.',
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: navy,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'REDE ${_network.toUpperCase()}  >  DISJUNTOR GERAL  >  BARRAMENTO',
                  style: const TextStyle(
                    color: yellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Divider(color: Colors.white24, height: 22),
                ...calculation.circuits.map(
                  (result) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      !result.protectionValid
                          ? 'Q${result.index}  ${result.load.name} • Seleção pendente'
                          : '${result.phase}  -- Q${result.index} ${result.breaker} A/${result.poles}P -- ${result.load.name}  [${_sectionLabel(result.conductor.section)} mm²]',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'monospace',
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _qdcView() {
    return ListView(
      key: const PageStorageKey('qdc-scroll'),
      padding: const EdgeInsets.all(16),
      children: [
        _introBanner(
          Icons.dashboard_customize_rounded,
          'Montador de QDC',
          'Monte o quadro e edite os fios. O orçamento é preenchido separadamente.',
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            key: const ValueKey('clear-qdc'),
            onPressed: _qdcDesign.devices.isEmpty && _qdcDesign.wires.isEmpty
                ? null
                : _clearQdc,
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('Apagar QDC'),
          ),
        ),
        const SizedBox(height: 14),
        _card(
          _dropdown<String>(
            'Tamanho do QDC',
            _qdcSize,
            ['12 módulos', '24 módulos'],
            (value) => setState(() => _qdcSize = value ?? _qdcSize),
            (value) => value,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            '$_qdcModules módulos de proteção desenhados. '
            '${_qdcModules > (_qdcSize == '12 módulos' ? 12 : 24) ? 'Atenção: o quadro selecionado é menor que a montagem; revise a capacidade do quadro.' : 'Conferir reserva e dimensões reais do fabricante.'}',
            style: TextStyle(
              fontSize: 12,
              color: _qdcModules > (_qdcSize == '12 módulos' ? 12 : 24)
                  ? const Color(0xFF9A3412)
                  : muted,
            ),
          ),
        ),
        const SizedBox(height: 14),
        _card(
          QdcEditor(
            design: _qdcDesign,
            catalog: qdcCatalog,
            onAddBudget: _openBudget,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _openBudget,
          icon: const Icon(Icons.receipt_long),
          label: const Text('Abrir orçamento manual'),
        ),
      ],
    );
  }

  Widget _diagnosticView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _introBanner(
          Icons.health_and_safety_rounded,
          'Verificações e diagnóstico',
          'Use os sintomas para organizar a investigação. Segurança vem antes de qualquer medição.',
        ),
        const SizedBox(height: 14),
        ...symptomGuides.map(
          (guide) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
              side: const BorderSide(color: line),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 6,
              ),
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFEAF1FF),
                foregroundColor: blue,
                child: Icon(guide.icon),
              ),
              title: Text(
                guide.title,
                style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
              ),
              subtitle: Text(guide.hint, style: const TextStyle(color: muted)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(guide.title)),
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _diagnosticDetail(guide),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _diagnosticDetail(SymptomGuide guide) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(guide.icon, color: blue),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  guide.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            guide.description,
            style: const TextStyle(color: muted, height: 1.45),
          ),
          const SizedBox(height: 14),
          _miniHeading('Possíveis causas'),
          ...guide.causes.map(
            (item) => _checkLine(item, Icons.help_outline_rounded),
          ),
          const SizedBox(height: 8),
          _miniHeading('O que observar'),
          ...guide.checks.map(
            (item) => _checkLine(item, Icons.check_circle_outline_rounded),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8DD),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              guide.nextStep,
              style: const TextStyle(
                color: ink,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _guideView() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _introBanner(
          Icons.menu_book_rounded,
          'Apostila rápida',
          'Um resumo para acompanhar o dimensionamento e conversar com o profissional responsável.',
        ),
        const SizedBox(height: 14),
        _guideCard(
          '1. Comece pelas cargas',
          'Liste iluminação, tomadas, chuveiro, motores, ar-condicionado e demais equipamentos. Registre potência, tensão, quantidade e comprimento do circuito.',
        ),
        _guideCard(
          '2. Fator de potência por circuito',
          'Informe o FP da carga: 100% é uma referência para carga puramente resistiva, como chuveiro; motores e equipamentos podem exigir outro valor. O campo não é uma margem genérica.',
        ),
        _guideCard(
          '3. Cabo e disjuntor',
          'A corrente de projeto considera potência, tensão, quantidade e fator de potência. O app calcula I\' = Ib/(Fg × Ft), compara com Iz orientativo e também verifica queda de tensão quando o comprimento é informado.',
        ),
        _guideCard(
          '4. Fases, curva e proteção',
          'Cargas 127 V são distribuídas entre as fases para reduzir o desequilíbrio; cargas fase-fase usam disjuntor bipolar. Curva B fica reservada às cargas resistivas; curva C é usada para motores, eletrodomésticos e TUGs.',
        ),
        _guideCard(
          '5. Proteções e quadro',
          'A lista sugere IDR 30 mA para avaliação dos circuitos aplicáveis e DPS Classe II. Confira aterramento, separação de neutro e proteção, identificação e compatibilidade com o esquema da instalação.',
        ),
        _guideCard(
          '6. Checklist antes de executar',
          'Confira tensão disponível, seção dos cabos, aperto dos bornes, continuidade do condutor de proteção, isolação, identificação dos circuitos e funcionamento dos dispositivos de proteção.',
        ),
        const SizedBox(height: 8),
        const Text(
          'Problemas reais e soluções',
          style: TextStyle(
            fontSize: 20,
            color: navy,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Abra cada caso para entender o sintoma, a causa mais comum e a correção adequada.',
          style: TextStyle(color: muted),
        ),
        const SizedBox(height: 10),
        ...practicalCases.map(_caseCard),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: navy,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            'A instalação elétrica deve ser projetada, executada e verificada por pessoa qualificada, seguindo a documentação do projeto e as normas aplicáveis. Em caso de dúvida, não improvise.',
            style: TextStyle(
              color: Colors.white,
              height: 1.45,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _guideCard(String title, String body) {
    return _card(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: navy2,
            ),
          ),
          const SizedBox(height: 7),
          Text(body, style: const TextStyle(color: muted, height: 1.45)),
        ],
      ),
    );
  }

  Widget _caseCard(PracticalCase item) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: item.icon == Icons.whatshot_rounded
              ? const Color(0xFFFFF0ED)
              : const Color(0xFFEAF1FF),
          foregroundColor: item.icon == Icons.whatshot_rounded
              ? const Color(0xFFB42318)
              : blue,
          child: Icon(item.icon, size: 20),
        ),
        title: Text(
          item.title,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            color: ink,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          item.scene,
          style: const TextStyle(color: muted, fontSize: 11, height: 1.25),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _caseText('Causa provável', item.cause),
          _caseText('Solução adequada', item.solution),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF8DD),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              'Atenção: ${item.warning}',
              style: const TextStyle(
                color: ink,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _caseText(String label, String body) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: navy2,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: const TextStyle(color: muted, fontSize: 12, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _introBanner(IconData icon, String title, String body) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: navy,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: yellow, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  body,
                  style: const TextStyle(color: Colors.white70, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Widget child) => Card(
    margin: EdgeInsets.zero,
    elevation: 0,
    color: Colors.white,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: line),
    ),
    child: Padding(padding: const EdgeInsets.all(16), child: child),
  );

  Widget _cardTitle(String title, String subtitle) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w800,
          color: ink,
        ),
      ),
      const SizedBox(height: 3),
      Text(subtitle, style: const TextStyle(fontSize: 12, color: muted)),
    ],
  );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    String? hint,
    TextInputType? keyboard,
  }) => TextField(
    controller: controller,
    keyboardType: keyboard,
    onChanged:
        (controller == _demandFactorController ||
            controller == _feederLengthController)
        ? (_) {
            if (_calculation != null) setState(() => _calculation = null);
          }
        : null,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
    ),
  );

  Widget _dropdown<T>(
    String label,
    T selected,
    List<T> values,
    ValueChanged<T?> onChanged,
    String Function(T) labelBuilder,
  ) {
    return DropdownButtonFormField<T>(
      initialValue: selected,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.arrow_drop_down_circle_outlined, size: 20),
      ),
      items: values
          .map(
            (value) => DropdownMenuItem<T>(
              value: value,
              child: Text(labelBuilder(value)),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _darkTag(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      label,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Widget _powerFactorTag(double factor) {
    final isUnit = factor >= .99;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isUnit ? const Color(0xFFEAF7F1) : const Color(0xFFFFF8DD),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        'FP ${(factor * 100).toStringAsFixed(0)}%',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: isUnit ? green : const Color(0xFF8A6200),
        ),
      ),
    );
  }

  Widget _metric(String label, String value, IconData icon) => Container(
    width: 158,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: pale,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: blue, size: 20),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: navy,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: const TextStyle(fontSize: 11, color: muted)),
      ],
    ),
  );

  Widget _resultPill(String label, String value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(9),
    ),
    child: RichText(
      text: TextSpan(
        style: const TextStyle(fontSize: 12, color: muted),
        children: [
          TextSpan(
            text: '$label  ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(
            text: value,
            style: const TextStyle(color: navy, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );

  Widget _miniHeading(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 5),
    child: Text(
      text,
      style: const TextStyle(fontWeight: FontWeight.w800, color: navy2),
    ),
  );

  Widget _checkLine(String text, IconData icon) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 17, color: green),
        const SizedBox(width: 7),
        Expanded(
          child: Text(text, style: const TextStyle(color: muted, height: 1.3)),
        ),
      ],
    ),
  );
}
