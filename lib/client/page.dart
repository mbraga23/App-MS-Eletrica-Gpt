import 'package:flutter/material.dart';
import '../budget/models.dart';

const _clientNavy = Color(0xFF102A49);
const _clientPale = Color(0xFFF5F8FC);
const _clientLine = Color(0xFFDCE4EE);
const _clientInk = Color(0xFF152238);

class ClientPage extends StatefulWidget {
  const ClientPage({super.key, required this.quote});
  final QuoteController quote;

  @override
  State<ClientPage> createState() => _ClientPageState();
}

class _ClientPageState extends State<ClientPage> {
  late final TextEditingController _name;
  late final TextEditingController _document;
  late final TextEditingController _phone;
  late final TextEditingController _email;
  late final TextEditingController _address;
  late final TextEditingController _city;
  late final TextEditingController _notes;

  QuoteController get quote => widget.quote;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: quote.client);
    _document = TextEditingController(text: quote.clientDocument);
    _phone = TextEditingController(text: quote.clientPhone);
    _email = TextEditingController(text: quote.clientEmail);
    _address = TextEditingController(text: quote.clientAddress);
    _city = TextEditingController(text: quote.clientCity);
    _notes = TextEditingController(text: quote.clientNotes);
  }

  @override
  void dispose() {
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
    IconData icon,
    ValueChanged<String> changed, {
    TextInputType? keyboard,
    int maxLines = 1,
    int maxLength = 180,
    String? hint,
  }) => TextField(
    key: ValueKey('client-field-$label'),
    controller: controller,
    onChanged: changed,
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
  Widget build(BuildContext context) => ListView(
    key: const PageStorageKey('client-scroll'),
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_clientNavy, Color(0xFF173F70)],
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DADOS DO CLIENTE',
              style: TextStyle(
                color: Color(0xFFFFD252),
                fontSize: 12,
                fontWeight: FontWeight.w800,
                letterSpacing: 1,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Preencha aqui.\nUse no orçamento e no PDF.',
              style: TextStyle(
                color: Colors.white,
                fontSize: 23,
                height: 1.12,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 12),
            Text(
              'Essas informações ficam vinculadas ao orçamento atual e não são apagadas ao limpar materiais.',
              style: TextStyle(color: Colors.white70, height: 1.4),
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
              'Identificação',
              style: TextStyle(
                color: _clientInk,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            _field(
              _name,
              'Nome do cliente',
              Icons.person_outline,
              (v) => quote.updateClient(name: v),
              hint: 'Nome completo ou razão social',
            ),
            const SizedBox(height: 12),
            _field(
              _document,
              'CPF / CNPJ',
              Icons.badge_outlined,
              (v) => quote.updateClient(document: v),
              keyboard: TextInputType.number,
            ),
            const SizedBox(height: 12),
            _field(
              _phone,
              'Telefone / WhatsApp',
              Icons.phone_outlined,
              (v) => quote.updateClient(phone: v),
              keyboard: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _field(
              _email,
              'E-mail',
              Icons.alternate_email,
              (v) => quote.updateClient(email: v),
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
              (v) => quote.updateClient(address: v),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            _field(
              _city,
              'Cidade / UF',
              Icons.map_outlined,
              (v) => quote.updateClient(city: v),
            ),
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
          (v) => quote.updateClient(notes: v),
          maxLines: 4,
          maxLength: 800,
          hint: 'Acesso, preferência de contato, detalhes para a visita...',
        ),
      ),
      const SizedBox(height: 12),
      const Text(
        'Ao exportar, o PDF usa os campos preenchidos aqui, além do nome do projeto e dos itens do orçamento. Confira os dados antes de enviar ao cliente.',
        style: TextStyle(color: Color(0xFF64748B), fontSize: 12, height: 1.4),
      ),
    ],
  );
}
