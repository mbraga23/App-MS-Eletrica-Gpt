import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../export/download.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';
import '../qdc/models.dart';
import 'models.dart';
import 'pdf_export.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({
    super.key,
    required this.controller,
    required this.catalog,
    required this.onConductorsChanged,
    required this.hasCalculation,
    this.onOpenClient,
  });
  final QuoteController controller;
  final List<QdcPart> catalog;
  final ValueChanged<int> onConductorsChanged;
  final bool hasCalculation;
  final VoidCallback? onOpenClient;
  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  QuoteController get quote => widget.controller;
  bool _exporting = false;
  Future<void> _edit({QuoteLine? item, QdcPart? part}) async {
    final name = TextEditingController(text: item?.name ?? part?.name ?? '');
    final unit = TextEditingController(text: item?.unit ?? part?.unit ?? 'un.');
    final qty = TextEditingController(text: numberPt(item?.quantity ?? 1));
    final price = TextEditingController(text: numberPt(item?.price ?? 0));
    final note = TextEditingController(
      text: item?.note ?? part?.description ?? '',
    );
    var auto = item != null && !item.manual && !item.overridden;
    final form = GlobalKey<FormState>();
    final result = await showDialog<QuoteEdit>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
          title: Text(
            item == null ? 'Adicionar item / serviço' : 'Editar item',
          ),
          content: SizedBox(
            width: 440,
            child: SingleChildScrollView(
              child: Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: name,
                      maxLength: 180,
                      decoration: const InputDecoration(
                        labelText: 'Descrição do item',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Informe a descrição.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: unit,
                      maxLength: 12,
                      decoration: const InputDecoration(
                        labelText: 'Unidade (m, un., serviço...)',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Informe a unidade.'
                          : null,
                    ),
                    if (item != null && !item.manual)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Quantidade automática'),
                        value: auto,
                        subtitle: const Text(
                          'Desative para fixar sua própria quantidade.',
                        ),
                        onChanged: (v) => setDialog(() {
                          auto = v!;
                          if (auto) qty.text = numberPt(item.automaticQuantity);
                        }),
                      ),
                    TextFormField(
                      key: const ValueKey('budget-quantity'),
                      controller: qty,
                      enabled: !auto,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantidade',
                      ),
                      validator: (v) => parseDecimal(v ?? '') == null
                          ? 'Informe um número válido ≥ 0.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('budget-price'),
                      controller: price,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Preço unitário (R\$)',
                      ),
                      validator: (v) => parseDecimal(v ?? '') == null
                          ? 'Informe um número válido ≥ 0.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: note,
                      maxLength: 600,
                      minLines: 2,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Observação / especificação',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(
                    context,
                    QuoteEdit(
                      name: name.text.trim(),
                      unit: unit.text.trim(),
                      price: parseDecimal(price.text)!,
                      quantity: auto ? null : parseDecimal(qty.text)!,
                      note: note.text.trim(),
                    ),
                  );
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        ),
      ),
    );
    if (result != null) {
      if (item == null) {
        quote.addManual(
          name: result.name,
          unit: result.unit,
          quantity: result.quantity ?? 1,
          price: result.price,
          note: result.note,
        );
      } else {
        quote.edit(item, result);
      }
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    for (final c in [name, unit, qty, price, note]) {
      c.dispose();
    }
  }

  Future<void> _catalog() async {
    var search = '';
    final part = await showModalBottomSheet<QdcPart>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .8,
          child: StatefulBuilder(
            builder: (context, setSheet) => Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextField(
                    decoration: const InputDecoration(
                      labelText: 'Buscar material no catálogo',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) => setSheet(() => search = v.toLowerCase()),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final p in widget.catalog.where(
                        (p) => p.name.toLowerCase().contains(search),
                      ))
                        ListTile(
                          title: Text(p.name),
                          subtitle: Text(
                            '${p.unit} • informe o preço unitário',
                          ),
                          trailing: const Icon(Icons.add),
                          onTap: () => Navigator.pop(context, p),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (part != null && mounted) await _edit(part: part);
  }

  Future<void> _export() async {
    final snapshot = quote.snapshot();
    if (snapshot.lines.isEmpty) return;
    if (snapshot.pending > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Orçamento com pendências'),
          content: Text(
            'Há ${snapshot.pending} item(ns) com quantidade, preço ou metragem pendente. '
            'Eles aparecerão sinalizados no PDF. Deseja exportar mesmo assim?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Revisar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Exportar assim'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }
    if (!mounted) return;
    setState(() => _exporting = true);
    try {
      final bytes = await buildQuotePdf(snapshot);
      if (!mounted) return;
      final fileName = 'orcamento-${DateTime.now().millisecondsSinceEpoch}.pdf';
      if (kIsWeb) {
        await download(bytes, fileName);
        return;
      }
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: const Text('Exportar orçamento')),
            body: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Use compartilhar para enviar o PDF, ou imprimir para escolher “Salvar como PDF” no Android.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
                Expanded(
                  child: PdfPreview(
                    build: (_) async => bytes,
                    pdfFileName: fileName,
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    allowPrinting: true,
                    allowSharing: true,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível exportar o PDF. Tente novamente; seus itens continuam no orçamento.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _clearAll() async {
    if (quote.lines.isEmpty) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Apagar orçamento?'),
        content: Text(
          quote.manualOnly
              ? 'Os itens manuais serão apagados. As seleções automáticas e o cliente serão preservados.'
              : 'Todos os materiais, itens manuais, preços e quantidades editados serão removidos da lista. Os dados do cliente serão preservados.',
        ),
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
            child: const Text('Apagar itens'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      quote.clearAll();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Itens do orçamento apagados; cliente preservado.'),
          ),
        );
      }
    }
  }

  Widget _text(
    String label,
    String value,
    ValueChanged<String> changed, {
    int lines = 1,
    int max = 180,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      // EditableText owns a scroll position; do not share the tile's bool key.
      key: PageStorageKey('budget-field-$label'),
      initialValue: value,
      onChanged: changed,
      maxLength: max,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, counterText: ''),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: quote,
    builder: (context, _) {
      final lines = quote.lines;
      return ListView(
        key: const PageStorageKey('budget-scroll'),
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Orçamento',
            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          const Text(
            'Confira cliente, itens e preços antes de exportar. Salve o PDF antes de fechar o app.',
          ),
          SwitchListTile(
            key: const ValueKey('manual-only'),
            contentPadding: EdgeInsets.zero,
            title: const Text('Só itens manuais'),
            subtitle: Text(
              quote.manualOnly
                  ? 'Materiais automáticos fora do total e do PDF. Desative para incluí-los.'
                  : 'Inclui materiais do Dimensionador e do QDC. Revise os circuitos de exemplo.',
            ),
            value: quote.manualOnly,
            onChanged: quote.setManualOnly,
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF102A49),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  quote.snapshot().pending > 0
                      ? 'TOTAL PARCIAL'
                      : 'TOTAL ESTIMADO',
                  style: const TextStyle(color: Colors.white70),
                ),
                Text(
                  money(quote.total),
                  key: const ValueKey('budget-total'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (quote.snapshot().pending > 0)
                  Text(
                    '${quote.snapshot().pending} item(ns) com valores ou metragens pendentes.',
                    style: const TextStyle(
                      color: Color(0xFFFFDC87),
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _exporting || lines.isEmpty ? null : _export,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _exporting ? 'Gerando PDF...' : 'Exportar PDF',
                      ),
                    ),
                    TextButton.icon(
                      key: const ValueKey('clear-budget'),
                      onPressed: lines.isEmpty ? null : _clearAll,
                      icon: const Icon(
                        Icons.delete_sweep_outlined,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'Apagar itens',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final text = [
                          'Orçamento - ${quote.project}',
                          for (final l in quote.lines)
                            '${l.name} | ${numberPt(l.quantity)} ${l.unit} | ${money(l.total)}',
                          'Total estimado: ${money(quote.total)}',
                        ].join('\n');
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Resumo copiado.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy, color: Colors.white),
                      label: const Text(
                        'Copiar resumo',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ExpansionTile(
            key: const PageStorageKey('budget-details-expanded'),
            title: const Text('Dados do orçamento'),
            initiallyExpanded: false,
            children: [
              _text(
                'Nome do orçamento',
                quote.project,
                (v) => quote.project = v,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  key: const ValueKey('budget-client-summary'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.person_outline),
                  title: Text(
                    quote.client.trim().isEmpty
                        ? 'Cliente não cadastrado'
                        : quote.client,
                  ),
                  subtitle: Text(
                    [
                      if (quote.clientPhone.trim().isNotEmpty)
                        quote.clientPhone,
                      if (quote.clientEmail.trim().isNotEmpty)
                        quote.clientEmail,
                      'Dados completos na aba Cliente',
                    ].join(' • '),
                  ),
                  trailing: widget.onOpenClient == null
                      ? null
                      : TextButton(
                          onPressed: widget.onOpenClient,
                          child: const Text('Abrir'),
                        ),
                ),
              ),
              _text(
                'Empresa / profissional',
                quote.company,
                (v) => quote.company = v,
              ),
              _text(
                'Contato do responsável',
                quote.contact,
                (v) => quote.contact = v,
              ),
              _text(
                'Validade',
                quote.validity,
                (v) => quote.validity = v,
                max: 100,
              ),
              _text(
                'Condições e observações',
                quote.notes,
                (v) => quote.notes = v,
                lines: 4,
                max: 1500,
              ),
            ],
          ),
          if (!quote.manualOnly)
            ExpansionTile(
              key: const PageStorageKey('budget-sources-expanded'),
              title: const Text('Origem e conciliação dos materiais'),
              subtitle: Text(
                quote.sumSources
                    ? 'Somar as duas fontes'
                    : 'Conciliar componentes iguais (maior quantidade)',
              ),
              children: [
                SwitchListTile(
                  title: const Text('Somar componentes iguais das duas abas'),
                  subtitle: const Text(
                    'Desligado: utiliza a maior quantidade para não duplicar a mesma peça. '
                    'Ligado: considera todas como peças diferentes. Confira a composição por item.',
                  ),
                  value: quote.sumSources,
                  onChanged: quote.setSumSources,
                ),
                DropdownButtonFormField<int>(
                  initialValue: quote.conductorsPerRun,
                  decoration: const InputDecoration(
                    labelText: 'Condutores por percurso no Dimensionador',
                  ),
                  items: [1, 2, 3, 4, 5]
                      .map(
                        (v) => DropdownMenuItem(
                          value: v,
                          child: Text('$v condutor(es)'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) widget.onConductorsChanged(v);
                  },
                ),
                const Padding(
                  padding: EdgeInsets.all(12),
                  child: Text(
                    'Estimativa de cabos: comprimento do circuito × quantidade de condutores acima. '
                    'Não é um cálculo de PE, retornos ou perdas. Cabos internos do QDC são somados, '
                    'mas dependem da metragem real informada em cada fio. Pixels não equivalem a metros.',
                    style: TextStyle(fontSize: 12),
                  ),
                ),
              ],
            ),
          if (!widget.hasCalculation && !quote.manualOnly)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Dimensionamento pendente: calcule ou recalcule na primeira aba. '
                'Por enquanto, os itens do QDC e os manuais permanecem aqui.',
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.add),
                label: const Text('Item / mão de obra'),
              ),
              OutlinedButton.icon(
                onPressed: _catalog,
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Catálogo'),
              ),
              if (quote.hasExcluded)
                TextButton(
                  onPressed: quote.restoreExcluded,
                  child: const Text('Restaurar excluídos'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (lines.isEmpty)
            const Text(
              'Nenhum item no orçamento. Inclua peças no QDC ou adicione itens manuais.',
            ),
          for (final item in lines)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${numberPt(item.quantity)} ${item.unit} × ${money(item.price)} = ${money(item.total)}',
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.manual
                          ? 'Item manual'
                          : 'Dimensionador: ${numberPt(item.dimensioner)} • QDC: ${numberPt(item.qdc)}'
                                ' • ${item.overridden ? 'quantidade fixada' : 'automático'}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    if (item.note.isNotEmpty)
                      Text(
                        item.note,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    if (item.pending || item.price == 0)
                      const Text(
                        'Revisar quantidade / preço pendente',
                        style: TextStyle(
                          color: Color(0xFF9A3412),
                          fontSize: 12,
                        ),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          key: ValueKey('edit-${item.id}'),
                          onPressed: () => _edit(item: item),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar'),
                        ),
                        TextButton(
                          onPressed: () => quote.remove(item),
                          child: const Text('Excluir'),
                        ),
                        if (!item.manual)
                          TextButton(
                            onPressed: () => quote.resetLine(item),
                            child: const Text('Restaurar automático'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 18),
          const Text(
            'Preços de referência, não cotações de fornecedor. Confirme materiais, marcas, '
            'frete, perdas e mão de obra. As edições são mantidas ao trocar de aba durante esta sessão.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      );
    },
  );
}
