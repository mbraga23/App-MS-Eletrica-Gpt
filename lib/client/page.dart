import '../budget/models.dart';
import 'package:flutter/material.dart';
import 'book.dart';

const _clientNavy = Color(0xFF102A49);
const _clientPale = Color(0xFFF5F8FC);
const _clientLine = Color(0xFFDCE4EE);
const _clientInk = Color(0xFF152238);

class CustomerForm extends StatefulWidget {
  const CustomerForm({super.key, required this.book, this.existing});
  final ClientBook book;
  final Customer? existing;

  @override
  State<CustomerForm> createState() => _CustomerFormState();
}

class _CustomerFormState extends State<CustomerForm> {
  late final TextEditingController _internal;
  late Stage stage;
  String? error;
  void _submit() {
    if (_name.text.trim().isEmpty) {
      setState(() => error = 'Informe o nome do cliente.');
      return;
    }
    widget.book.submit(
      existing: widget.existing,
      name: _name.text,
      stage: stage,
      document: _document.text,
      phone: _phone.text,
      email: _email.text,
      address: _address.text,
      city: _city.text,
      notes: _notes.text,
      internal: _internal.text,
    );
    Navigator.pop(context, true);
  }

  late final TextEditingController _name;
  late final TextEditingController _document;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _notes;

  @override
  void initState() {
    super.initState();
    final quote = widget.existing?.quote;
    stage = widget.existing?.stage ?? Stage.contact;
    _internal = TextEditingController(text: widget.existing?.internalNote);
    _name = TextEditingController(text: quote?.client);
    _document = TextEditingController(text: quote?.clientDocument);
    _phone = TextEditingController(text: quote?.clientPhone);
    _email = TextEditingController(text: quote?.clientEmail);
    _address = TextEditingController(text: quote?.clientAddress);
    _city = TextEditingController(text: quote?.clientCity);
    _notes = TextEditingController(text: quote?.clientNotes);
  }

  @override
  void dispose() {
    _internal.dispose();
    _name.dispose();
    _document.dispose();
    _phone.dispose();
    _email.dispose();
    _address.dispose();
    _city.dispose();
    _notes.dispose();
    super.dispose();
  }

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
    int maxLines = 1,
    int maxLength = 180,
    String? hint,
  }) => TextField(
    key: ValueKey('client-field-$label'),
    controller: controller,

    keyboardType: keyboard,
    maxLines: maxLines,
    maxLength: maxLength,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      counterText: '',
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _clientPale,
    appBar: AppBar(
      title: Text(widget.existing == null ? 'Novo cliente' : 'Editar cliente'),
    ),
    bottomNavigationBar: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 5, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (error != null)
              Text(error!, style: const TextStyle(color: Colors.red)),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('client-save'),
                onPressed: _submit,
                icon: const Icon(Icons.check),
                label: const Text('Salvar cliente'),
              ),
            ),
          ],
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.existing == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    widget.book.active == null
                        ? 'O orçamento e a vistoria sem cliente serão vinculados a este cadastro.'
                        : 'O novo cliente começa com orçamento e vistoria em branco.',
                  ),
                ),
              DropdownButtonFormField<Stage>(
                key: const ValueKey('client-stage'),
                initialValue: stage,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Situação do atendimento',
                ),
                items: [
                  for (final s in Stage.values)
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (v) => setState(() => stage = v!),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _clientLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Identificação',
                      style: TextStyle(
                        color: _clientInk,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _field(
                      _name,
                      'Nome do cliente',
                      Icons.person_outline,
                      hint: 'Nome completo ou razão social',
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _document,
                      'CPF / CNPJ',
                      Icons.badge_outlined,
                      keyboard: TextInputType.number,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _phone,
                      'Telefone / WhatsApp',
                      Icons.phone_outlined,
                      keyboard: TextInputType.phone,
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _email,
                      'E-mail',
                      Icons.alternate_email,
                      keyboard: TextInputType.emailAddress,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _clientLine),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Endereço da obra',
                      style: TextStyle(
                        color: _clientInk,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'O endereço aparece no PDF para facilitar a identificação do serviço.',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 12),
                    ),
                    const SizedBox(height: 12),
                    _field(
                      _address,
                      'Rua, número, bairro e complemento',
                      Icons.location_on_outlined,
                      maxLines: 2,
                    ),
                    const SizedBox(height: 12),
                    _field(_city, 'Cidade / UF', Icons.map_outlined),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _clientPale,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _clientLine),
                ),
                child: _field(
                  _notes,
                  'Observações sobre o cliente ou a obra',
                  Icons.notes_outlined,
                  maxLines: 4,
                  maxLength: 800,
                  hint: 'Detalhes da obra que podem aparecer na proposta',
                ),
              ),
              const Text(
                'As observações acima aparecem no PDF do orçamento.',
                style: TextStyle(fontSize: 12, color: Color(0xff64748b)),
              ),
              const SizedBox(height: 16),
              _field(
                _internal,
                'Nota interna',
                Icons.lock_outline,
                maxLines: 3,
                maxLength: 800,
                hint: 'Retorno, negociação e próximos passos',
              ),
              const SizedBox(height: 6),
              const Text(
                'A nota interna e o histórico de status ficam fora dos PDFs.',
                style: TextStyle(fontSize: 12, color: Color(0xff64748b)),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    ),
  );
}

class ClientPage extends StatefulWidget {
  final ClientBook book;
  final VoidCallback onQuote, onWallbox;
  const ClientPage({
    super.key,
    required this.book,
    required this.onQuote,
    required this.onWallbox,
  });
  @override
  State<ClientPage> createState() => _ClientPageState();
}

String _time(DateTime d) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(d.day)}/${two(d.month)}/${d.year} às ${two(d.hour)}:${two(d.minute)}';
}

class _ClientPageState extends State<ClientPage>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  ClientBook get book => widget.book;
  final search = TextEditingController();
  Stage? filter;

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> _edit([Customer? record]) async {
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomerForm(book: book, existing: record),
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        filter = null;
        search.clear();
      });
      await book.settled;
      if (mounted && book.state.value == SaveState.saved) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cliente salvo neste dispositivo.'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  Future<void> _stage(Customer c) async {
    final picked = await showModalBottomSheet<Stage>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * .8,
          ),
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 18),
            children: [
              ListTile(
                title: Text(
                  c.quote.client,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                subtitle: const Text('Situação do atendimento'),
              ),
              for (final stage in Stage.values)
                ListTile(
                  key: ValueKey('choose-${stage.name}'),
                  selected: c.stage == stage,
                  leading: Icon(
                    c.stage == stage
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                  ),
                  title: Text(stage.label),
                  onTap: () => Navigator.pop(ctx, stage),
                ),
              const Divider(),
              const ListTile(
                title: Text(
                  'Histórico de status',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              for (final change in c.history.reversed)
                ListTile(
                  dense: true,
                  leading: const Icon(Icons.history),
                  title: Text(change.stage.label),
                  subtitle: Text(_time(change.at)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null && mounted) {
      book.changeStage(c, picked);
      setState(() => filter = null);
    }
  }

  Future<void> _delete(Customer c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir cliente?'),
        content: Text(
          'O cadastro de ${c.quote.client}, o histórico, a vistoria e o orçamento serão apagados deste dispositivo. Os PDFs já exportados permanecem nos seus arquivos.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade800),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Excluir cliente'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) book.delete(c);
  }

  Widget _card(Customer c) {
    final q = c.quote;
    final active = c == book.active;
    final shade = switch (c.stage) {
      Stage.done || Stage.closed => const Color(0xff087852),
      Stage.lost => const Color(0xff9f341c),
      Stage.awaiting || Stage.quoted => const Color(0xff905500),
      _ => const Color(0xff174fa8),
    };
    return Container(
      key: ValueKey(c.id),
      padding: const EdgeInsets.all(15),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: active ? const Color(0xff1769e0) : _clientLine,
          width: active ? 1.6 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: const Color(0xffe9f1ff),
                foregroundColor: const Color(0xff165cbb),
                child: Text(q.client.characters.first.toUpperCase()),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (active)
                      const Text(
                        'EM USO',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: Color(0xff1769e0),
                          letterSpacing: 1.2,
                        ),
                      ),
                    Text(
                      q.client,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (q.clientPhone.isNotEmpty || q.clientCity.isNotEmpty)
                      Text(
                        [
                          q.clientPhone,
                          q.clientCity,
                        ].where((v) => v.isNotEmpty).join(' • '),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff516580),
                        ),
                      ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Opções do cliente',
                onSelected: (v) {
                  if (v == 'edit') _edit(c);
                  if (v == 'remove') _delete(c);
                  if (v == 'stage') _stage(c);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Editar cadastro')),
                  PopupMenuItem(
                    value: 'stage',
                    child: Text('Status e histórico'),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text('Excluir cliente'),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: ValueKey('stage-${c.id}'),
              onPressed: () => _stage(c),
              style: TextButton.styleFrom(
                foregroundColor: shade,
                backgroundColor: shade.withValues(alpha: .09),
              ),
              label: Text(c.stage.label),
              icon: const Icon(Icons.expand_more, size: 18),
            ),
          ),
          Text(
            'Desde ${_time(c.history.last.at)}',
            style: const TextStyle(fontSize: 12, color: Color(0xff64748b)),
          ),
          if (c.internalNote.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                c.internalNote,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          const Divider(height: 22),
          ListenableBuilder(
            listenable: q,
            builder: (ctx, _) => Text(
              q.lines.isEmpty
                  ? 'Sem itens no orçamento'
                  : '${q.lines.length} ${q.lines.length == 1 ? 'item' : 'itens'}  •  ${money(q.total)}${q.snapshot().pending > 0 ? '  •  Preço pendente' : ''}',
              style: const TextStyle(
                color: _clientNavy,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: ValueKey('quote-${c.id}'),
                onPressed: () {
                  book.select(c);
                  widget.onQuote();
                },
                icon: const Icon(Icons.receipt_long_outlined, size: 18),
                label: const Text('Orçamento'),
              ),
              OutlinedButton.icon(
                onPressed: () {
                  book.select(c);
                  widget.onWallbox();
                },
                icon: const Icon(Icons.ev_station_outlined, size: 18),
                label: const Text('Wallbox'),
              ),
              if (!active)
                TextButton(
                  onPressed: () => book.select(c),
                  child: const Text('Selecionar'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final all = book.records;
    final term = search.text.trim().toLowerCase();
    final results = all.where((c) {
      final q = c.quote;
      final text = [
        q.client,
        q.clientPhone,
        q.clientCity,
        q.clientDocument,
        q.clientEmail,
        q.clientAddress,
      ].join(' ').toLowerCase();
      final digits = term.replaceAll(RegExp(r'\D'), '');
      return (filter == null || c.stage == filter) &&
          (text.contains(term) ||
              digits.isNotEmpty &&
                  [q.clientPhone, q.clientDocument].any(
                    (s) => s.replaceAll(RegExp(r'\D'), '').contains(digits),
                  ));
    }).toList();
    return ListView.builder(
      key: const PageStorageKey('clients-scroll'),
      padding: const EdgeInsets.all(16),
      itemCount: results.isEmpty ? 2 : results.length + 1,
      itemBuilder: (ctx, index) {
        if (index > 0) {
          if (results.isEmpty) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 28),
              child: Text(
                all.isEmpty
                    ? 'Cadastre o primeiro cliente para acompanhar seus orçamentos.'
                    : 'Nenhum cliente encontrado.',
                textAlign: TextAlign.center,
              ),
            );
          }
          return _card(results[index - 1]);
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _clientNavy,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Clientes',
                    style: TextStyle(
                      fontSize: 24,
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${all.length} ${all.length == 1 ? 'cadastro' : 'cadastros'}   •   '
                    '${all.where((r) => r.stage == Stage.awaiting).length} aguardando fechamento',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    key: const ValueKey('new-client'),
                    onPressed: () => _edit(),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xffffc928),
                      foregroundColor: _clientNavy,
                    ),
                    icon: const Icon(Icons.person_add_alt),
                    label: const Text('Novo cliente'),
                  ),
                ],
              ),
            ),
            if (book.active != null)
              TextButton.icon(
                key: const ValueKey('loose-draft'),
                onPressed: () => book.select(null),
                icon: const Icon(Icons.person_off_outlined, size: 18),
                label: const Text('Usar rascunho sem cliente'),
              ),
            if (all.isNotEmpty) ...[
              const SizedBox(height: 10),
              TextField(
                controller: search,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Buscar por nome, telefone ou cidade',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: term.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(search.clear),
                          icon: const Icon(Icons.close),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<Stage?>(
                key: ValueKey('filter-${filter?.name}'),
                initialValue: filter,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.filter_list),
                  labelText: 'Filtrar por status',
                ),
                items: [
                  const DropdownMenuItem(
                    value: null,
                    child: Text('Todos os status'),
                  ),
                  for (final s in Stage.values)
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (s) => setState(() => filter = s),
              ),
              const SizedBox(height: 14),
            ],
          ],
        );
      },
    );
  }
}
