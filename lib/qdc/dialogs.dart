import 'package:flutter/material.dart';
import 'models.dart';
import '../budget/models.dart';

Future<void> configurePart(
  BuildContext context,
  QdcDesign design,
  List<QdcPart> catalog, {
  QdcDevice? device,
}) async {
  var kind = device?.kind ?? DeviceKind.breaker;
  var poles = device?.poles ?? 1;
  if (kind == DeviceKind.idr && poles != 2 && poles != 4) poles = 2;
  var amps =
      int.tryParse(
        RegExp(r'\d+').firstMatch(device?.rating ?? '')?.group(0) ?? '',
      ) ??
      32;
  if (kind == DeviceKind.idr && ![25, 40, 63, 80].contains(amps)) amps = 63;
  QdcPart? selected;
  await showDialog<void>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setDialog) {
        final validPoles = kind == DeviceKind.idr ? [2, 4] : [1, 2, 3];
        final ampOptions = kind == DeviceKind.idr
            ? [25, 40, 63, 80]
            : [6, 10, 16, 20, 25, 32, 40, 50, 63];
        return AlertDialog(
          title: Text(
            device == null ? 'Inserir componente' : 'Modelo do componente',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<DeviceKind>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: 'Componente'),
                  items:
                      [DeviceKind.breaker, DeviceKind.idr, DeviceKind.phaseBar]
                          .map(
                            (k) => DropdownMenuItem(
                              value: k,
                              child: Text(
                                k == DeviceKind.breaker
                                    ? 'Disjuntor'
                                    : k == DeviceKind.idr
                                    ? 'IDR / DR'
                                    : 'Pente de fase',
                              ),
                            ),
                          )
                          .toList(),
                  onChanged: device != null
                      ? null
                      : (v) => setDialog(() {
                          kind = v!;
                          poles = kind == DeviceKind.idr ? 2 : 1;
                          amps = kind == DeviceKind.idr ? 63 : 32;
                        }),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  key: ValueKey('polos-$kind'),
                  initialValue: poles,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: kind == DeviceKind.phaseBar
                        ? 'Fases do pente'
                        : 'Polos',
                  ),
                  items: validPoles
                      .map(
                        (p) => DropdownMenuItem(
                          value: p,
                          child: Text(
                            kind == DeviceKind.phaseBar
                                ? [
                                    'Monofásico (L1)',
                                    'Bifásico (L1 / L2)',
                                    'Trifásico (L1 / L2 / L3)',
                                  ][p - 1]
                                : '$p polos',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setDialog(() => poles = v!),
                ),
                if (kind != DeviceKind.phaseBar) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    key: ValueKey('corrente-$kind'),
                    initialValue: amps,
                    decoration: const InputDecoration(
                      labelText: 'Corrente nominal',
                    ),
                    items: ampOptions
                        .map(
                          (a) =>
                              DropdownMenuItem(value: a, child: Text('$a A')),
                        )
                        .toList(),
                    onChanged: (v) => setDialog(() => amps = v!),
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  kind == DeviceKind.idr
                      ? 'IDR 2P: fase + neutro ou duas fases, conforme fabricante. '
                            'IDR 4P: até três fases + neutro. Rede bifásica com neutro pode exigir 4P. '
                            'Não confunda número de fases com polos.'
                      : 'Confira corrente, passo dos módulos e compatibilidade dos bornes. '
                            'A escolha aqui altera a ilustração e o orçamento, não dimensiona a proteção.',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final id = kind == DeviceKind.phaseBar
                    ? poles == 1
                          ? 'barramento-fase'
                          : 'barramento-fase-${poles}p'
                    : kind == DeviceKind.idr
                    ? amps == 63
                          ? 'idr-${poles}p'
                          : 'idr-${poles}p-$amps'
                    : 'dj-${poles}p-$amps';
                selected = catalog.firstWhere((p) => p.id == id);
                Navigator.pop(dialogContext);
              },
              child: Text(device == null ? 'Inserir' : 'Aplicar'),
            ),
          ],
        );
      },
    ),
  );
  if (selected == null || !context.mounted) return;
  if (device == null) {
    design.add(selected!);
    return;
  }
  final lost = design.wiresLostByReplacement(device.id, selected!);
  if (lost > 0) {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Bornes removidos'),
        content: Text(
          'A troca remove $lost fio(s) conectado(s) aos polos que deixarão de existir. '
          'As outras ligações serão preservadas. É possível desfazer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Trocar modelo'),
          ),
        ],
      ),
    );
    if (ok != true) return;
  }
  design.replaceDevice(device.id, selected!);
}

Future<void> editWireDetails(
  BuildContext context,
  QdcDesign design,
  WireData wire,
) async {
  final length = TextEditingController(text: numberPt(wire.lengthMeters));
  final key = GlobalKey<FormState>();
  var section = wire.section;
  final updated = await showDialog<WireData>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setDialog) => AlertDialog(
        title: const Text('Cabo do QDC'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<double>(
                initialValue: section,
                decoration: const InputDecoration(labelText: 'Seção (mm²)'),
                items: [1.5, 2.5, 4.0, 6.0, 10.0, 16.0]
                    .map(
                      (v) => DropdownMenuItem(
                        value: v,
                        child: Text(numberPt(v, 1)),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setDialog(() => section = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: length,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Comprimento real (m)',
                ),
                validator: (v) => parseDecimal(v ?? '') == null
                    ? 'Informe um número positivo ou zero.'
                    : null,
              ),
              const SizedBox(height: 10),
              const Text(
                'Sem escala: pixels não viram metros. Informe a metragem medida. '
                'Zero deixa o cabo como pendência no orçamento. A seção não é calculada pelo editor.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(
                  context,
                  wire.copyWith(
                    section: section,
                    lengthMeters: parseDecimal(length.text)!,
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
  // Dialog dismissal completes before disposing its text controllers.
  await Future<void>.delayed(const Duration(milliseconds: 250));
  length.dispose();
  if (updated != null) design.updateWire(updated);
}
