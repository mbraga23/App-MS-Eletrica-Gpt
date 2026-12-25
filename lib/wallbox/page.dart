import 'package:flutter/material.dart';
import '../budget/models.dart';
import '../export/download.dart';
import 'model.dart';
import 'report.dart';

const _navy = Color(0xff102a49),
    _blue = Color(0xff1769e0),
    _amber = Color(0xffffc928);

class WallboxPage extends StatefulWidget {
  const WallboxPage({super.key, required this.data, required this.quote});
  final Inspection data;
  final QuoteController quote;
  @override
  State<WallboxPage> createState() => _WallboxPageState();
}

class _WallboxPageState extends State<WallboxPage> {
  Inspection get w => widget.data;
  QuoteController get q => widget.quote;
  bool busy = false;
  Future<void> _report() async {
    setState(() => busy = true);
    try {
      final snapshot = q.snapshot();
      final bytes = await inspectionPdf(w, snapshot);
      await download(
        bytes,
        'vistoria-wallbox-${snapshot.date.millisecondsSinceEpoch}.pdf',
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Falha ao gerar o PDF. Revise os dados e tente novamente.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _clear() async {
    final clear = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Limpar a vistoria?'),
        content: const Text(
          'Os dados desta ficha serão apagados. O cliente e o orçamento ficarão como estão.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Limpar'),
          ),
        ],
      ),
    );
    if (clear == true && mounted) Navigator.pop(context, 'clear');
  }

  Widget field(
    String label,
    String value,
    ValueChanged<String> save, {
    int lines = 1,
  }) => TextFormField(
    key: ValueKey('wb-$label'),
    initialValue: value,
    maxLength: lines > 1 ? 900 : 120,
    maxLines: lines,
    decoration: InputDecoration(
      labelText: label,
      counterText: '',
      alignLabelWithHint: true,
    ),
    onChanged: (v) => setState(() => save(v)),
  );
  Widget numeric(Input k) {
    final text = w.fields[k] ?? '';
    return TextFormField(
      key: ValueKey('wb-${k.name}'),
      initialValue: text,
      maxLength: 12,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: k.label,
        suffixText: k.unit,
        counterText: '',
        errorText: text.isNotEmpty && w.value(k) == null
            ? 'Confira o valor e a unidade'
            : null,
      ),
      onChanged: (v) => setState(() => w.fields[k] = v),
    );
  }

  Widget grid(List<Widget> widgets) => LayoutBuilder(
    builder: (ctx, c) {
      final width = c.maxWidth >= 580 ? (c.maxWidth - 14) / 2 : c.maxWidth;
      return Wrap(
        spacing: 14,
        runSpacing: 15,
        children: [
          for (final input in widgets) SizedBox(width: width, child: input),
        ],
      );
    },
  );
  Widget panel(IconData icon, String title, List<Widget> widgets) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xffdce4ee)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: _blue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _navy,
                  fontSize: 17,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...widgets,
      ],
    ),
  );
  Widget summary() => Container(
    key: const ValueKey('wb-results'),
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: _navy,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          w.summary,
          style: const TextStyle(
            color: _amber,
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        for (final e in w.readings.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    e.key,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                Text(
                  e.value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        if (w.missing.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'Pendências • ${w.missing.join(', ')}',
              style: const TextStyle(color: Colors.white70, fontSize: 12),
            ),
          ),
        for (final a in w.alerts)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              a,
              style: const TextStyle(
                color: _amber,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        const Divider(color: Colors.white24, height: 24),
        const Text(
          warning,
          style: TextStyle(color: Colors.white, fontSize: 12, height: 1.4),
        ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Conferir Wallbox'),
      actions: [
        IconButton(
          onPressed: busy ? null : _clear,
          tooltip: 'Limpar vistoria',
          icon: const Icon(Icons.restart_alt),
        ),
      ],
    ),
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: SingleChildScrollView(
            key: const ValueKey('wb-scroll'),
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: _navy,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.ev_station_outlined, color: _amber),
                          SizedBox(width: 10),
                          Text(
                            'VISTORIA DE RECARGA',
                            style: TextStyle(
                              color: _amber,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        q.client.trim().isEmpty
                            ? 'Cliente não informado'
                            : q.client,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      if (q.clientAddress.isNotEmpty)
                        Text(
                          q.clientAddress,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      const SizedBox(height: 10),
                      Text(
                        '${w.reviewed} de ${items.length} itens conferidos',
                        style: const TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: w.reviewed / items.length,
                        color: _amber,
                        backgroundColor: Colors.white24,
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.pop(context, 'client'),
                        icon: const Icon(Icons.person_outline),
                        label: const Text('Dados do cliente'),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                panel(Icons.badge_outlined, 'Equipamento e local', [
                  grid([
                    field('Marca e modelo', w.model, (s) => w.model = s),
                    field('Veículo', w.vehicle, (s) => w.vehicle = s),
                    field('Unidade consumidora', w.uc, (s) => w.uc = s),
                    field(
                      'Distribuidora e protocolo',
                      w.protocol,
                      (s) => w.protocol = s,
                    ),
                    field(
                      'Responsável pela vistoria',
                      w.technician,
                      (s) => w.technician = s,
                    ),
                    field(
                      'Manual ou referência técnica',
                      w.reference,
                      (s) => w.reference = s,
                    ),
                  ]),
                ]),
                panel(Icons.bolt, 'Circuito de recarga', [
                  const Text(
                    assumptions,
                    style: TextStyle(fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  grid([
                    DropdownButtonFormField<bool>(
                      key: const ValueKey('wb-connection'),
                      initialValue: w.three,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Ligação do carregador',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: false,
                          child: Text('Dois condutores ativos'),
                        ),
                        DropdownMenuItem(
                          value: true,
                          child: Text('Trifásico equilibrado'),
                        ),
                      ],
                      onChanged: (v) => setState(() => w.three = v),
                    ),
                    for (final k in Input.values.take(6)) numeric(k),
                    field(
                      'Cabo, seção e método',
                      w.section,
                      (s) => w.section = s,
                    ),
                    for (final k in Input.values.skip(6)) numeric(k),
                  ]),
                  const SizedBox(height: 8),
                  const Material(
                    color: Colors.transparent,
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      title: Text('Como é calculado'),
                      children: [Text(formulas), SizedBox(height: 12)],
                    ),
                  ),
                ]),
                summary(),
                panel(Icons.fact_check_outlined, 'Conferência em campo', [
                  for (var i = 0; i < items.length; i++) ...[
                    Text(
                      '${i + 1}. ${items[i]}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final state in CheckState.values)
                          ChoiceChip(
                            key: ValueKey('check-$i-${state.name}'),
                            showCheckmark: false,
                            selectedColor: switch (state) {
                              CheckState.open => const Color(0xffffebae),
                              CheckState.reviewed => const Color(0xffbee9d6),
                              CheckState.fix => const Color(0xffffcabc),
                            },
                            label: Text(
                              state.label,
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: w.checks[i] == state,
                            onSelected: (_) =>
                                setState(() => w.checks[i] = state),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],
                  field(
                    'Observações e medidas necessárias',
                    w.notes,
                    (s) => w.notes = s,
                    lines: 4,
                  ),
                ]),
                const SizedBox(height: 16),
                const Text(
                  'A vistoria fica na sessão atual. Exporte a ficha antes de fechar o app ou trocar de cliente.',
                  style: TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('wb-report'),
                  onPressed: busy ? null : _report,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    busy ? 'Gerando ficha...' : 'Exportar vistoria em PDF',
                  ),
                ),
                OutlinedButton.icon(
                  key: const ValueKey('wb-quote'),
                  onPressed: busy
                      ? null
                      : () => Navigator.pop(context, 'budget'),
                  icon: const Icon(Icons.request_quote_outlined),
                  label: Text(
                    q.hasWallbox
                        ? 'Abrir orçamento'
                        : 'Orçar instalação de Wallbox',
                  ),
                ),
                const Text(
                  'O orçamento inclui o serviço e outros itens manuais. Informe os preços e revise o escopo. O dimensionamento e o QDC podem ser incluídos na aba Orçamento.',
                  style: TextStyle(fontSize: 12, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
