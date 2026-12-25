import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import '../export/download.dart';
import 'package:flutter/services.dart';
import 'package:printing/printing.dart';

import 'models.dart';
import 'pdf_export.dart';

class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key, required this.controller, this.onOpenClient});
  final QuoteController controller;
  final VoidCallback? onOpenClient;
  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  QuoteController get quote => widget.controller;
  bool _exporting = false;
  Future<void> _edit({QuoteLine? item}) async {
    final name = TextEditingController(text: item?.name ?? '');
    final unit = TextEditingController(text: item?.unit ?? 'un.');
    final qty = TextEditingController(text: quantityPt(item?.quantity ?? 1));
    final price = TextEditingController(
      text: item == null || item.pending ? '' : numberPt(item.price),
    );
    final note = TextEditingController(text: item?.note ?? '');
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
                      key: const ValueKey('budget-name'),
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
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const ValueKey('budget-quantity'),
                      controller: qty,

                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Quantidade',
                      ),
                      validator: (v) =>
                          (parseDecimal(v ?? '', decimals: 3) ?? 0) <= 0
                          ? 'Use uma quantidade positiva com até 3 casas.'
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
                        helperText: 'Em branco para definir depois',
                      ),
                      validator: (v) =>
                          (v ?? '').trim().isNotEmpty &&
                              parseDecimal(v ?? '') == null
                          ? 'Informe o preço com até 2 casas decimais.'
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
                      price: parseDecimal(price.text) ?? 0,
                      quantity: parseDecimal(qty.text, decimals: 3)!,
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
    if (result != null && mounted) {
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

  Future<void> _export() async {
    final snapshot = quote.snapshot();
    if (snapshot.lines.isEmpty) return;
    if (snapshot.pending > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Orçamento com pendências'),
          content: Text(
            'Há ${snapshot.pending} item(ns) com preço pendente. '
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
        content: const Text(
          'Apenas os itens deste orçamento serão apagados. O cadastro e a vistoria serão preservados.',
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
            content: Text('Os itens foram apagados. O cliente foi preservado.'),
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
      onChanged: (v) {
        changed(v);
        quote.changed();
      },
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
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xff102a49),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Orçamento',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (widget.onOpenClient != null)
                      TextButton.icon(
                        onPressed: widget.onOpenClient,
                        icon: const Icon(Icons.people_outline, size: 18),
                        label: const Text('Clientes'),
                        style: TextButton.styleFrom(
                          foregroundColor: const Color(0xffffd252),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  quote.client.isEmpty ? 'Rascunho sem cliente' : quote.client,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Divider(height: 25, color: Colors.white24),
                Text(
                  '${lines.length} ${lines.length == 1 ? 'item' : 'itens'}   •   ${quote.snapshot().pending > 0 ? 'Total parcial' : 'Total'}',
                  style: const TextStyle(color: Colors.white70),
                ),
                Text(
                  money(quote.total),
                  key: const ValueKey('budget-total'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 30,
                  ),
                ),
                if (quote.snapshot().pending > 0)
                  Text(
                    '${quote.snapshot().pending} com preço pendente',
                    style: const TextStyle(color: Color(0xffffd252)),
                  ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const ValueKey('add-item'),
                  onPressed: () => _edit(),
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar item'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xffffc928),
                    foregroundColor: const Color(0xff102a49),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              FilledButton.tonalIcon(
                onPressed: _exporting || lines.isEmpty ? null : _export,
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                label: Text(_exporting ? 'Gerando PDF...' : 'Exportar PDF'),
              ),
              IconButton(
                tooltip: 'Copiar resumo',
                onPressed: lines.isEmpty
                    ? null
                    : () async {
                        final text = [
                          'Orçamento - ${quote.snapshot().project}',
                          for (final l in lines)
                            '${l.name} | ${quantityPt(l.quantity)} ${l.unit} | ${l.pending ? 'Preço pendente' : money(l.total)}',
                          '${quote.snapshot().pending > 0 ? 'Total parcial' : 'Total'}: ${money(quote.total)}',
                        ].join('\n');
                        await Clipboard.setData(ClipboardData(text: text));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Resumo copiado.')),
                          );
                        }
                      },
                icon: const Icon(Icons.copy_outlined, size: 19),
              ),
              TextButton(
                key: const ValueKey('clear-budget'),
                onPressed: lines.isEmpty ? null : _clearAll,
                child: const Text('Apagar itens'),
              ),
            ],
          ),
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
                      'Dados completos na aba Clientes',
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
          const SizedBox(height: 10),
          if (lines.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28, horizontal: 12),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 46,
                    color: Color(0xff617895),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Nenhum item no orçamento.',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Toque em Adicionar item para lançar um material ou serviço com quantidade e preço.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xff516580)),
                  ),
                ],
              ),
            ),
          for (final item in lines)
            Card(
              key: ValueKey('line-${item.id}'),
              color: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
                side: const BorderSide(color: Color(0xffdce4ee)),
              ),
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${quantityPt(item.quantity)} ${item.unit}  ×  ${item.pending ? 'Preço pendente' : money(item.price)}',
                    ),
                    if (item.note.isNotEmpty)
                      Text(
                        item.note,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Color(0xff64748b),
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.pending ? 'A definir' : money(item.total),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xff174b9a),
                            ),
                          ),
                        ),
                        TextButton(
                          key: ValueKey('edit-${item.id}'),
                          onPressed: () => _edit(item: item),
                          child: const Text('Editar'),
                        ),
                        IconButton(
                          tooltip: 'Excluir item',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('Excluir item?'),
                                content: Text(item.name),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('Excluir'),
                                  ),
                                ],
                              ),
                            );
                            if (ok == true && mounted) quote.remove(item);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (lines.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => _edit(),
              icon: const Icon(Icons.add),
              label: const Text('Adicionar outro item'),
            ),
        ],
      );
    },
  );
}
