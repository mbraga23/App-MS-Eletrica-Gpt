import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'content.dart';
import 'illustrations.dart';

const _navy = Color(0xFF102A49), _blue = Color(0xFF1769E0);

String _normalize(String value) => value
    .toLowerCase()
    .replaceAll(RegExp('[áàâãä]'), 'a')
    .replaceAll(RegExp('[éèêë]'), 'e')
    .replaceAll(RegExp('[íìîï]'), 'i')
    .replaceAll(RegExp('[óòôõö]'), 'o')
    .replaceAll(RegExp('[úùûü]'), 'u')
    .replaceAll('ç', 'c');

Widget caseArt(HomeCase topic) => AspectRatio(
  aspectRatio: CaseIllustration.width / CaseIllustration.height,
  child: Semantics(
    label:
        'Ilustração do caso ${topic.id}: ${topic.focus}. Hipótese, não esquema de execução.',
    child: CustomPaint(
      key: ValueKey('case-art-${topic.id}'),
      painter: CaseIllustration(topic),
    ),
  ),
);

class ResidentialGuidePage extends StatefulWidget {
  const ResidentialGuidePage({super.key});
  @override
  State<ResidentialGuidePage> createState() => _ResidentialGuidePageState();
}

class _ResidentialGuidePageState extends State<ResidentialGuidePage> {
  final _search = TextEditingController();
  String _category = 'Todos';
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _normalize(
      _search.text,
    ).split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final matches = homeCases
        .where(
          (c) =>
              (_category == 'Todos' || c.category == _category) &&
              words.every((w) => _normalize(c.searchable).contains(w)),
        )
        .toList();
    return ListView(
      key: const PageStorageKey('residential-guide-scroll'),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: _navy,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'GUIA RESIDENCIAL · 25 CASOS',
                style: TextStyle(
                  color: Color(0xFFFFD252),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'Entenda os sinais.\nInvestigue com segurança.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Apostila ilustrada, disponível sem internet. Erros e problemas comuns: '
                'sintomas, causas prováveis e o que o profissional precisa conferir.',
                style: TextStyle(color: Colors.white70, height: 1.4),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Seleção didática, não ranking estatístico. Os casos são exemplos: '
          'um mesmo sintoma pode ter várias causas. As ilustrações não autorizam intervenções nem representam projeto executivo.',
          style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('guide-search'),
          controller: _search,
          decoration: InputDecoration(
            labelText: 'Buscar sintoma, causa ou equipamento',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Limpar busca',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.clear),
                  ),
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          key: const ValueKey('guide-category'),
          initialValue: _category,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Assunto'),
          items: [
            'Todos',
            ...homeCases.map((c) => c.category).toSet(),
          ].map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
          onChanged: (v) => setState(() => _category = v ?? 'Todos'),
        ),
        const SizedBox(height: 14),
        Text(
          '${matches.length} de 25 casos',
          key: const ValueKey('guide-count'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (matches.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Nenhum caso encontrado. Tente outra palavra ou mude o assunto.',
            ),
          ),
        for (final topic in matches)
          Card(
            key: ValueKey('guide-case-${topic.id}'),
            margin: const EdgeInsets.only(bottom: 16),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => GuideCasePage(initialId: topic.id),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  caseArt(topic),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${topic.id.toString().padLeft(2, '0')}. ${topic.title}',
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _navy,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${topic.category} · ${topic.urgency}',
                          style: TextStyle(
                            color: topic.urgency == 'Urgente'
                                ? const Color(0xFFB42318)
                                : _blue,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          topic.symptom,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Ler causas e explicação >',
                          style: TextStyle(
                            color: _blue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        const Text(
          'Fontes técnicas e de segurança aparecem ao final de cada caso. '
          'Conteúdo consultado em setembro de 2026; seguir também o manual do equipamento e as regras locais.',
          style: TextStyle(fontSize: 12),
        ),
      ],
    );
  }
}

class GuideCasePage extends StatefulWidget {
  const GuideCasePage({super.key, required this.initialId});
  final int initialId;
  @override
  State<GuideCasePage> createState() => _GuideCasePageState();
}

class _GuideCasePageState extends State<GuideCasePage> {
  late int _index;
  final _scroll = ScrollController();
  @override
  void initState() {
    super.initState();
    _index = widget.initialId - 1;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _go(int delta) {
    setState(() => _index += delta);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget _section(String title, String body, IconData icon, {Color? color}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFDCE4EE)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color ?? _blue, size: 21),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: color ?? _navy,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: const TextStyle(fontSize: 15, height: 1.55)),
          ],
        ),
      );
  Future<void> _zoom(HomeCase topic) => showDialog<void>(
    context: context,
    builder: (context) => Dialog.fullscreen(
      child: Scaffold(
        backgroundColor: _navy,
        appBar: AppBar(title: Text('Ilustração · caso ${topic.id}')),
        body: InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(child: caseArt(topic)),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final topic = homeCases[_index];
    return Scaffold(
      appBar: AppBar(
        title: Text('Caso ${topic.id} de 25'),
        actions: [
          IconButton(
            tooltip: 'Caso anterior',
            onPressed: _index > 0 ? () => _go(-1) : null,
            icon: const Icon(Icons.chevron_left),
          ),
          IconButton(
            tooltip: 'Próximo caso',
            onPressed: _index < 24 ? () => _go(1) : null,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      body: ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            topic.title,
            key: ValueKey('case-title-${topic.id}'),
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _navy,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${topic.category} · ${topic.urgency}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: caseArt(topic),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => _zoom(topic),
              icon: const Icon(Icons.zoom_in),
              label: const Text('Ampliar ilustração'),
            ),
          ),
          _section(
            'Como o problema costuma aparecer',
            topic.symptom,
            Icons.visibility_outlined,
          ),
          _section(
            'Por que isso pode acontecer',
            topic.explanation,
            Icons.lightbulb_outline,
          ),
          _section(
            'Causas prováveis — não é diagnóstico',
            topic.causes.map((c) => '• $c').join('\n\n'),
            Icons.search,
          ),
          _section(
            'O que observar sem desmontar',
            topic.observe,
            Icons.fact_check_outlined,
          ),
          _section(
            'O que o profissional deve conferir',
            topic.professional,
            Icons.engineering_outlined,
          ),
          _section(
            'O que não fazer',
            topic.avoid,
            Icons.block,
            color: const Color(0xFFB42318),
          ),
          Container(
            padding: const EdgeInsets.all(15),
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2DD),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Choque, fumaça, cheiro forte ou ruído de arco exigem interromper o uso e afastar pessoas. '
              'Não toque em vítima ainda em contato com eletricidade e não jogue água em equipamento energizado. '
              'Desligue a alimentação somente se isso puder ser feito com segurança. Em emergência no Brasil: 193 (Bombeiros) ou 192 (SAMU).',
              style: TextStyle(fontSize: 13, height: 1.45),
            ),
          ),
          ExpansionTile(
            key: PageStorageKey('guide-sources-${topic.id}'),
            title: const Text('Fontes para consulta'),
            subtitle: const Text(
              'Links copiáveis; o capítulo funciona sem internet.',
            ),
            children: [
              for (final id in topic.sources)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        guideSources[id]!.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      SelectableText(
                        guideSources[id]!.url,
                        key: PageStorageKey('guide-url-${topic.id}-$id'),
                        style: const TextStyle(fontSize: 12, color: _blue),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: guideSources[id]!.url),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Link copiado.')),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy, size: 17),
                        label: const Text('Copiar link'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _index > 0 ? () => _go(-1) : null,
                  child: const Text('Anterior'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _index < 24 ? () => _go(1) : null,
                  child: const Text('Próximo caso'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Material educacional. As imagens são hipóteses visuais e não esquemas de ligação. '
            'Trabalhos na instalação devem ser realizados por profissional qualificado, com desenergização e verificação apropriadas.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
        ],
      ),
    );
  }
}
