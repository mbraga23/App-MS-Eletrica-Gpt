import 'package:flutter/material.dart';
import 'models.dart';
import '../budget/models.dart';
import '../catalog.dart' show catalogPart;

String terminalLabel(QdcDevice device, int index) {
  if (device.modular) {
    final lower = index >= device.poles;
    return '${lower ? 'Inferior' : 'Superior'} ${(index % device.poles) + 1} (borne ${index + 1})';
  }
  if (device.kind == DeviceKind.phaseBar) {
    return 'Dente ${index + 1} · L${index % device.poles + 1}';
  }
  return 'Borne ${index + 1}';
}

String connectionLabel(QdcDesign design, PortRef ref) {
  if (ref.isFree) return 'Ponta livre';
  final d = design.device(ref.deviceId);
  return d == null
      ? 'Componente removido'
      : '${d.label} · ${terminalLabel(d, ref.index)}';
}

/// Route owns controllers; no delayed disposal racing the dialog animation.
class WireForm extends StatefulWidget {
  const WireForm({super.key, required this.design, this.wire});
  final QdcDesign design;
  final WireData? wire;
  @override
  State<WireForm> createState() => _WireFormState();
}

class _WireFormState extends State<WireForm> {
  final _form = GlobalKey<FormState>();
  late PortRef _from, _to;
  late Color _color;
  late double _section;
  late final TextEditingController _length;
  bool _keepRoute = true;
  String? _error;
  QdcDesign get design => widget.design;
  @override
  void initState() {
    super.initState();
    final ports = design.connectableDevices;
    _from =
        widget.wire?.from ??
        (ports.isEmpty
            ? const PortRef.free(Offset(40, 500))
            : PortRef(ports.first.id, 0));
    _to =
        widget.wire?.to ??
        (ports.length < 2
            ? const PortRef.free(Offset(500, 500))
            : PortRef(ports[1].id, 0));
    _color = widget.wire?.color ?? wireRed;
    _section = widget.wire?.section ?? 2.5;
    _length = TextEditingController(
      text: numberPt(widget.wire?.lengthMeters ?? 0),
    );
  }

  @override
  void dispose() {
    _length.dispose();
    super.dispose();
  }

  Widget _endpoint(
    String title,
    String key,
    PortRef value,
    ValueChanged<PortRef> changed,
  ) {
    final device = design.device(value.deviceId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        const Text(
          'Somente componentes presentes neste QDC.',
          style: TextStyle(fontSize: 12),
        ),
        DropdownButtonFormField<String>(
          key: ValueKey('$key-device'),
          initialValue: value.deviceId,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Componente'),
          items: [
            const DropdownMenuItem(
              value: '',
              child: Text('Ponta livre (sem componente)'),
            ),
            for (var i = 0; i < design.devices.length; i++)
              if (design.devices[i].terminals.isNotEmpty)
                DropdownMenuItem(
                  value: design.devices[i].id,
                  child: Text(
                    '${design.devices[i].label} · item ${i + 1}',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
          ],
          onChanged: (id) {
            if (id == null || id == value.deviceId) return;
            changed(
              id.isEmpty
                  ? PortRef.free(design.port(value) ?? const Offset(60, 600))
                  : PortRef(id, 0),
            );
          },
        ),
        PopupMenuButton<String>(
          key: ValueKey('$key-add-component'),
          tooltip: 'Inserir ponto no QDC',
          onSelected: (id) {
            final added = design.add(catalogPart(id));
            if (added.isNotEmpty) changed(PortRef(added, 0));
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'qdc-entrada', child: Text('Nova entrada')),
            PopupMenuItem(value: 'qdc-saida', child: Text('Nova saída')),
            PopupMenuItem(
              value: 'barramento-neutro',
              child: Text('Barramento de neutro'),
            ),
            PopupMenuItem(
              value: 'barramento-terra',
              child: Text('Barramento de terra'),
            ),
            PopupMenuItem(
              value: 'barramento-fase',
              child: Text('Pente monofásico · 12 dentes'),
            ),
          ],
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              '+ Inserir entrada, saída ou barramento',
              style: TextStyle(color: Color(0xFF1769E0)),
            ),
          ),
        ),
        if (device != null) ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<int>(
            key: ValueKey('$key-port-${device.id}'),
            initialValue: value.index,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Borne'),
            items: [
              for (var i = 0; i < device.terminals.length; i++)
                DropdownMenuItem(
                  value: i,
                  child: Text(terminalLabel(device, i)),
                ),
            ],
            onChanged: (index) {
              if (index != null) changed(PortRef(device.id, index));
            },
          ),
        ] else
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'A ponta fica na posição atual. Para reposicioná-la, use Traçado no desenho.',
              style: TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    if (_from == _to) {
      setState(
        () => _error = 'Origem e destino não podem ser o mesmo borne ou ponto.',
      );
      return;
    }
    if (design.wires.any(
      (w) =>
          w.id != widget.wire?.id &&
          ((w.from == _from && w.to == _to) ||
              (w.to == _from && w.from == _to)),
    )) {
      setState(
        () => _error =
            'Já existe um fio entre esses dois pontos. Edite a ligação existente.',
      );
      return;
    }
    if (widget.wire != null && design.wire(widget.wire!.id) == null) {
      setState(
        () => _error =
            'Este fio foi removido. Feche a edição e atualize a lista.',
      );
      return;
    }
    if (widget.wire == null) {
      if (!design.connect(
        _from,
        _to,
        _color,
        section: _section,
        lengthMeters: parseDecimal(_length.text)!,
      )) {
        return;
      }
    } else {
      design.updateWire(
        widget.wire!.copyWith(
          from: _from,
          to: _to,
          color: _color,
          section: _section,
          lengthMeters: parseDecimal(_length.text)!,
          via: _keepRoute ? widget.wire!.via : const [],
        ),
      );
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final isNpe = {
      design.device(_from.deviceId)?.kind,
      design.device(_to.deviceId)?.kind,
    }.containsAll({DeviceKind.earthBar, DeviceKind.neutralBar});
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.wire == null ? 'Adicionar fio' : 'Editar ligação'),
      ),
      body: SafeArea(
        child: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _endpoint(
                'Origem · vem de',
                'wire-from',
                _from,
                (value) => setState(() {
                  _from = value;
                  _error = null;
                }),
              ),
              const SizedBox(height: 22),
              _endpoint(
                'Destino · vai para',
                'wire-to',
                _to,
                (value) => setState(() {
                  _to = value;
                  _error = null;
                }),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 6,
                children: [
                  for (final color in [
                    (wireRed, 'Vermelho'),
                    (wireBlack, 'Preto'),
                    (wireBlue, 'Azul'),
                    (wireGreen, 'Verde'),
                  ])
                    ChoiceChip(
                      label: Text(color.$2),
                      selected: _color == color.$1,
                      avatar: Icon(Icons.circle, color: color.$1, size: 14),
                      onSelected: (_) => setState(() => _color = color.$1),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<double>(
                key: const ValueKey('wire-section'),
                initialValue: _section,
                decoration: const InputDecoration(
                  labelText: 'Seção do cabo (mm²)',
                ),
                items: [1.5, 2.5, 4.0, 6.0, 10.0, 16.0]
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(numberPt(v, 1)),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _section = v);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('wire-length'),
                controller: _length,
                decoration: const InputDecoration(
                  labelText: 'Comprimento real (m)',
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (v) => parseDecimal(v ?? '') == null
                    ? 'Informe um número ≥ 0.'
                    : null,
              ),
              const SizedBox(height: 8),
              const Text(
                'Zero mantém a metragem pendente no orçamento. A seção é uma escolha manual, não um dimensionamento automático.',
                style: TextStyle(fontSize: 12),
              ),
              if (widget.wire != null)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Manter curvas do fio'),
                  subtitle: const Text(
                    'Desligue para recalcular o caminho visual entre os novos pontos.',
                  ),
                  value: _keepRoute,
                  onChanged: (v) => setState(() => _keepRoute = v),
                ),
              if (isNpe)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'Ligação N–PE desenhada: no TN-S eles permanecem separados. '
                    'O app permite ilustrar, mas não aprova a conexão para execução.',
                    style: TextStyle(
                      color: Color(0xFF9A3412),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('save-wire'),
                onPressed: _save,
                icon: const Icon(Icons.check),
                label: const Text('Salvar ligação'),
              ),
              const SizedBox(height: 10),
              const Text(
                'A alteração atualiza o desenho e o orçamento. Desfazer restaura a ligação anterior.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openWireForm(
  BuildContext context,
  QdcDesign design, {
  WireData? wire,
}) => Navigator.push<void>(
  context,
  MaterialPageRoute(
    builder: (_) => WireForm(design: design, wire: wire),
  ),
);
