import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'models.dart';
import 'painter.dart';
import 'dialogs.dart';
import 'wire_form.dart';

enum EditorMode { move, wire, route, navigate }

enum PartFilter {
  all('Todas as peças'),
  mono('Disjuntores monopolares'),
  bi('Disjuntores bipolares'),
  tri('Disjuntores tripolares'),
  comb('Pentes de fase'),
  bars('Barramentos N / PE'),
  idr('IDR / DR'),
  dps('DPS'),
  io('Entradas e saídas'),
  connectors('Conectores'),
  rails('Trilhos');

  const PartFilter(this.label);
  final String label;
  bool matches(QdcPart part) {
    final kind = kindForPart(part);
    if (kind == null) return false;
    return switch (this) {
      all => true,
      mono => kind == DeviceKind.breaker && partPoles(part) == 1,
      bi => kind == DeviceKind.breaker && partPoles(part) == 2,
      tri => kind == DeviceKind.breaker && partPoles(part) == 3,
      comb => kind == DeviceKind.phaseBar,
      bars => kind == DeviceKind.neutralBar || kind == DeviceKind.earthBar,
      idr => kind == DeviceKind.idr,
      dps => kind == DeviceKind.dps,
      io => part.id == 'qdc-entrada' || part.id == 'qdc-saida',
      connectors => part.id == 'conector-3',
      rails => kind == DeviceKind.rail,
    };
  }
}

class QdcEditor extends StatefulWidget {
  const QdcEditor({
    super.key,
    required this.design,
    required this.catalog,
    required this.onAddBudget,
    this.fullScreen = false,
  });
  final QdcDesign design;
  final List<QdcPart> catalog;
  final ValueChanged<QdcPart> onAddBudget;
  final bool fullScreen;
  @override
  State<QdcEditor> createState() => _QdcEditorState();
}

class _QdcEditorState extends State<QdcEditor> {
  final _transform = TransformationController();
  final _canvas = GlobalKey();
  EditorMode _mode = EditorMode.move;
  Color _color = wireRed;
  String? _selected;
  String? _selectedWire;
  final List<Offset> _draftVia = [];
  List<Offset> _editingAnchors = [];
  int _handle = -1;
  PortRef? _from;
  Offset? _preview, _dragOffset;
  double _fitScale = 1;
  double _lastWidth = 0;
  int? _pointer;
  Offset? _pointerDown;
  bool _moved = false;
  bool _presentation = false;
  PartFilter _partFilter = PartFilter.all;
  bool _onlyInstalled = false;
  QdcDesign get design => widget.design;

  @override
  void initState() {
    super.initState();
    design.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    design.removeListener(_changed);
    _transform.dispose();
    super.dispose();
  }

  Offset _point(Offset global) =>
      (_canvas.currentContext!.findRenderObject() as RenderBox).globalToLocal(
        global,
      );
  void _modeTo(EditorMode mode) => setState(() {
    _mode = mode;
    _from = null;
    _preview = null;
    _draftVia.clear();
  });
  void _fit() {
    _transform.value = Matrix4.diagonal3Values(_fitScale, _fitScale, 1);
  }

  void _zoom(double factor) {
    final old = _transform.value.getMaxScaleOnAxis();
    final scale = (old * factor).clamp(_fitScale, 4.0);
    _transform.value = Matrix4.diagonal3Values(scale, scale, 1);
    _modeTo(EditorMode.navigate);
  }

  PortRef _endpoint(Offset point) =>
      design.hitPort(point) ?? PortRef.free(point);

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final v = b - a;
    if (v.distanceSquared == 0) return (p - a).distance;
    final t = (((p - a).dx * v.dx + (p - a).dy * v.dy) / v.distanceSquared)
        .clamp(0.0, 1.0);
    return (p - (a + v * t)).distance;
  }

  String? _wireAt(Offset point) {
    var best = 14.0;
    String? hit;
    for (final w in design.wires.reversed) {
      final points = wirePoints(design, w);
      for (var i = 1; i < points.length; i++) {
        final distance = _distanceToSegment(point, points[i - 1], points[i]);
        if (distance < best) {
          best = distance;
          hit = w.id;
        }
      }
    }
    return hit;
  }

  void _tap(Offset point) {
    if (_mode == EditorMode.route) {
      setState(() => _selectedWire = _wireAt(point));
      return;
    }
    if (_mode == EditorMode.wire) {
      if (_from == null) {
        setState(() {
          _from = _endpoint(point);
          _preview = point;
          _draftVia.clear();
        });
      } else {
        final to = design.hitPort(point);
        if (to != null) {
          _connect(to);
        } else {
          setState(() {
            _draftVia.add(point);
            _preview = point;
          });
        }
      }
    } else {
      setState(() => _selected = design.hitDevice(point)?.id);
    }
  }

  void _connect(PortRef? to) {
    if (_from != null && to != null) {
      design.connect(_from!, to, _color, via: _draftVia);
    }
    setState(() {
      _from = null;
      _preview = null;
      _draftVia.clear();
    });
  }

  void _panStart(Offset point) {
    if (_mode == EditorMode.route) {
      final id = _selectedWire ?? _wireAt(point);
      final w = id == null ? null : design.wire(id);
      if (w == null) return;
      _selectedWire = id;
      _editingAnchors = wirePoints(design, w);
      _handle = -1;
      var best = 16.0;
      for (var i = 0; i < _editingAnchors.length; i++) {
        final distance = (point - _editingAnchors[i]).distance;
        if (distance < best) {
          best = distance;
          _handle = i;
        }
      }
      if (_handle < 0) {
        var segment = -1;
        best = 16;
        for (var i = 1; i < _editingAnchors.length; i++) {
          final distance = _distanceToSegment(
            point,
            _editingAnchors[i - 1],
            _editingAnchors[i],
          );
          if (distance < best) {
            best = distance;
            segment = i;
          }
        }
        if (segment < 0) return;
        _editingAnchors.insert(segment, point);
        _handle = segment;
      }
      design.beginMove();
      return;
    }
    if (_mode == EditorMode.wire) {
      setState(() {
        _from = _endpoint(point);
        _preview = point;
        _draftVia.clear();
      });
    } else {
      final d = design.hitDevice(point);
      _selected = d?.id;
      _dragOffset = d == null ? null : point - d.position;
      if (d != null) design.beginMove();
      setState(() {});
    }
  }

  void _panUpdate(Offset point) {
    if (_mode == EditorMode.route) {
      final w = _selectedWire == null ? null : design.wire(_selectedWire!);
      if (w == null || _handle < 0) return;
      _editingAnchors[_handle] = point;
      design.updateWire(
        w.copyWith(
          from: _handle == 0 ? _endpoint(point) : w.from,
          to: _handle == _editingAnchors.length - 1 ? _endpoint(point) : w.to,
          via: _editingAnchors.sublist(1, _editingAnchors.length - 1),
        ),
        remember: false,
      );
    } else if (_mode == EditorMode.wire) {
      setState(() => _preview = point);
    } else if (_selected != null && _dragOffset != null) {
      design.move(_selected!, point - _dragOffset!);
    }
  }

  void _panEnd() {
    if (_mode == EditorMode.route) {
      design.endWireEdit();
      _handle = -1;
    } else if (_mode == EditorMode.wire) {
      _connect(_preview == null ? null : _endpoint(_preview!));
    } else if (_selected != null && _dragOffset != null) {
      design.endMove(_selected!);
    }
    _dragOffset = null;
  }

  void _panCancel() {
    design.cancelMove();
    setState(() {
      _from = null;
      _preview = null;
      _dragOffset = null;
      _draftVia.clear();
      _handle = -1;
    });
  }

  QdcPart? get _selectedPart {
    final id = _selected == null ? null : design.device(_selected!)?.partId;
    for (final p in widget.catalog) {
      if (p.id == id) return p;
    }
    return null;
  }

  void _budget(QdcPart part) {
    if (widget.fullScreen) Navigator.pop(context);
    widget.onAddBudget(part);
  }

  Future<void> _wireList() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .78,
          child: ListenableBuilder(
            listenable: design,
            builder: (context, _) => Column(
              children: [
                const ListTile(
                  title: Text('Ligações do desenho'),
                  subtitle: Text(
                    'Edite origem, destino, bornes, cor, seção e metragem sem tocar no desenho.',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.icon(
                      onPressed: () => openWireForm(context, design),
                      icon: const Icon(Icons.add),
                      label: const Text('Adicionar fio pela lista'),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    children: [
                      for (final w in design.wires)
                        ListTile(
                          key: ValueKey('wire-row-${w.id}'),
                          leading: Icon(Icons.horizontal_rule, color: w.color),
                          title: Text(
                            '${connectionLabel(design, w.from)} > ${connectionLabel(design, w.to)}',
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            '${w.section} mm² • ${w.lengthMeters > 0 ? '${w.lengthMeters} m' : 'metragem a informar'}',
                          ),
                          onTap: () => openWireForm(context, design, wire: w),
                          trailing: IconButton(
                            tooltip: 'Remover fio',
                            onPressed: () => design.removeWire(w.id),
                            icon: const Icon(Icons.delete_outline),
                          ),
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
  }

  Future<void> _fullScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('QDC • apresentação')),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: QdcEditor(
                design: design,
                catalog: widget.catalog,
                onAddBudget: widget.onAddBudget,
                fullScreen: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final part = _selectedPart;
    final d = _selected == null ? null : design.device(_selected!);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final item in [
              (EditorMode.move, 'Mover', Icons.open_with),
              (EditorMode.wire, 'Fios', Icons.cable),
              (EditorMode.route, 'Traçado', Icons.timeline),
              (EditorMode.navigate, 'Zoom', Icons.pan_tool_alt),
            ])
              ChoiceChip(
                avatar: Icon(item.$3, size: 16),
                label: Text(item.$2),
                selected: _mode == item.$1 && !_presentation,
                onSelected: (_) {
                  _presentation = false;
                  _modeTo(item.$1);
                },
              ),
            IconButton(
              tooltip: 'Desfazer',
              onPressed: design.canUndo ? design.undo : null,
              icon: const Icon(Icons.undo),
            ),
            IconButton(
              tooltip: 'Ver quadro inteiro',
              onPressed: _fit,
              icon: const Icon(Icons.fit_screen),
            ),
            if (!widget.fullScreen)
              IconButton(
                tooltip: 'Tela cheia',
                onPressed: _fullScreen,
                icon: const Icon(Icons.fullscreen),
              ),
          ],
        ),
        if ((_mode == EditorMode.wire || _mode == EditorMode.route) &&
            !_presentation) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final item in [
                (wireRed, 'Vermelho'),
                (wireBlack, 'Preto'),
                (wireBlue, 'Azul'),
                (wireGreen, 'Verde'),
              ])
                ChoiceChip(
                  label: Text(item.$2, style: const TextStyle(fontSize: 11)),
                  avatar: Icon(Icons.circle, color: item.$1, size: 12),
                  selected: _color == item.$1,
                  onSelected: (_) {
                    setState(() => _color = item.$1);
                    final w = _selectedWire == null
                        ? null
                        : design.wire(_selectedWire!);
                    if (_mode == EditorMode.route && w != null) {
                      design.updateWire(w.copyWith(color: item.$1));
                    }
                  },
                ),
            ],
          ),
        ],
        const SizedBox(height: 6),
        Text(
          _presentation
              ? 'Arraste para navegar; amplie com dois dedos.'
              : _mode == EditorMode.wire
              ? 'Toque na origem, marque curvas no espaço e toque no destino. Ou arraste entre quaisquer pontos.'
              : _mode == EditorMode.route
              ? 'Toque em um fio; arraste os pontos brancos ou um trecho para criar uma curva. As pontas também podem ser movidas.'
              : _mode == EditorMode.move
              ? 'Arraste uma peça. Toque para selecionar e editar.'
              : 'Amplie com dois dedos e arraste para navegar.',
          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
        ),
        const SizedBox(height: 10),
        if (_from != null && _mode == EditorMode.wire)
          Wrap(
            spacing: 8,
            children: [
              TextButton(
                onPressed: _preview == null
                    ? null
                    : () {
                        final end = _preview!;
                        if (_draftVia.isNotEmpty && _draftVia.last == end) {
                          _draftVia.removeLast();
                        }
                        _connect(PortRef.free(end));
                      },
                child: const Text('Finalizar ponta livre'),
              ),
              TextButton(
                onPressed: _draftVia.isEmpty
                    ? null
                    : () => setState(() {
                        _draftVia.removeLast();
                        _preview = _draftVia.isEmpty
                            ? design.port(_from!)
                            : _draftVia.last;
                      }),
                child: const Text('Voltar ponto'),
              ),
              TextButton(
                onPressed: _panCancel,
                child: const Text('Cancelar fio'),
              ),
            ],
          ),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final viewportHeight = math.min(
              widget.fullScreen ? 760.0 : 590.0,
              width * design.height / designWidth,
            );
            _fitScale = math.min(
              width / designWidth,
              viewportHeight / design.height,
            );
            if (_lastWidth != width) {
              _lastWidth = width;
              _fit();
            }
            final navigate = _mode == EditorMode.navigate || _presentation;
            return ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: viewportHeight,
                width: width,
                child: InteractiveViewer(
                  key: const ValueKey('qdc-viewport'),
                  transformationController: _transform,
                  constrained: false,
                  minScale: math.min(.1, _fitScale),
                  maxScale: 4,
                  panEnabled: navigate,
                  scaleEnabled: navigate,
                  alignment: Alignment.topLeft,
                  child: IgnorePointer(
                    ignoring: navigate,
                    child: RawGestureDetector(
                      gestures: {
                        EagerGestureRecognizer:
                            GestureRecognizerFactoryWithHandlers<
                              EagerGestureRecognizer
                            >(() => EagerGestureRecognizer(), (_) {}),
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Listener(
                        behavior: HitTestBehavior.opaque,
                        onPointerDown: (event) {
                          if (_pointer != null) return;
                          _pointer = event.pointer;
                          _pointerDown = _point(event.position);
                          _moved = false;
                        },
                        onPointerMove: (event) {
                          if (_pointer != event.pointer ||
                              _pointerDown == null) {
                            return;
                          }
                          final point = _point(event.position);
                          if (!_moved && (point - _pointerDown!).distance > 3) {
                            _moved = true;
                            _panStart(_pointerDown!);
                          }
                          if (_moved) _panUpdate(point);
                        },
                        onPointerUp: (event) {
                          if (_pointer != event.pointer) return;
                          if (_moved) {
                            _panEnd();
                          } else {
                            _tap(_point(event.position));
                          }
                          _pointer = null;
                          _pointerDown = null;
                        },
                        onPointerCancel: (event) {
                          if (_pointer != event.pointer) return;
                          _panCancel();
                          _pointer = null;
                          _pointerDown = null;
                        },
                        child: SizedBox(
                          key: _canvas,
                          width: designWidth,
                          height: design.height,
                          child: CustomPaint(
                            key: const ValueKey('qdc-artwork'),
                            painter: QdcScenePainter(
                              design: design,
                              selected: _selected,
                              showPorts: _mode == EditorMode.wire,
                              from: _from,
                              preview: _preview,
                              wireColor: _color,
                              presentation: _presentation,
                              selectedWire: _mode == EditorMode.route
                                  ? _selectedWire
                                  : null,
                              draftVia: _draftVia,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton(
              tooltip: 'Diminuir zoom',
              onPressed: () => _zoom(.8),
              icon: const Icon(Icons.remove_circle_outline),
            ),
            IconButton(
              tooltip: 'Aumentar zoom',
              onPressed: () => _zoom(1.3),
              icon: const Icon(Icons.add_circle_outline),
            ),
            TextButton.icon(
              onPressed: () => setState(() {
                _presentation = !_presentation;
                _from = null;
                _preview = null;
              }),
              icon: Icon(
                _presentation ? Icons.edit_outlined : Icons.visibility_outlined,
              ),
              label: Text(_presentation ? 'Editar' : 'Apresentar'),
            ),
            TextButton(
              onPressed: _wireList,
              child: Text('${design.wires.length} fios'),
            ),
          ],
        ),
        if (d != null && !_presentation)
          Container(
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEDF3FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Selecionado: ${d.label}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    if (d.kind == DeviceKind.breaker ||
                        d.kind == DeviceKind.idr ||
                        d.kind == DeviceKind.phaseBar)
                      TextButton.icon(
                        onPressed: () => configurePart(
                          context,
                          design,
                          widget.catalog,
                          device: d,
                        ),
                        icon: const Icon(Icons.tune),
                        label: const Text('Polos / modelo'),
                      ),
                    if (part != null)
                      TextButton.icon(
                        onPressed: () => _budget(part),
                        icon: const Icon(Icons.playlist_add),
                        label: const Text('Ver orçamento'),
                      ),
                    TextButton.icon(
                      onPressed: () {
                        design.removeDevice(d.id);
                        setState(() => _selected = null);
                      },
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Remover peça'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (!_presentation) ...[
          if (_mode == EditorMode.route &&
              _selectedWire != null &&
              design.wire(_selectedWire!) != null)
            Wrap(
              spacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () => editWireDetails(
                    context,
                    design,
                    design.wire(_selectedWire!)!,
                  ),
                  icon: const Icon(Icons.straighten),
                  label: const Text('Seção / metragem'),
                ),
                TextButton(
                  onPressed: () {
                    design.removeWire(_selectedWire!);
                    setState(() => _selectedWire = null);
                  },
                  child: const Text('Remover fio'),
                ),
              ],
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => configurePart(context, design, widget.catalog),
            icon: const Icon(Icons.add),
            label: const Text('Inserir por polos / fases'),
          ),
          const Text(
            'Peças do quadro',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          const Text(
            'Trilhos de 12 módulos: 12 disjuntores 1P ou 6 disjuntores 2P.',
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<PartFilter>(
            key: const ValueKey('qdc-part-filter'),
            initialValue: _partFilter,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Filtrar peças'),
            items: PartFilter.values
                .map(
                  (filter) => DropdownMenuItem(
                    value: filter,
                    child: Text(filter.label),
                  ),
                )
                .toList(),
            onChanged: (filter) {
              if (filter != null) setState(() => _partFilter = filter);
            },
          ),
          FilterChip(
            key: const ValueKey('qdc-only-installed'),
            label: const Text('Somente peças já no quadro'),
            selected: _onlyInstalled,
            onSelected: (value) => setState(() => _onlyInstalled = value),
          ),
          const Text(
            'Toque para inserir a peça no desenho.',
            style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 178,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final part in widget.catalog.where(
                  (p) =>
                      _partFilter.matches(p) &&
                      (!_onlyInstalled ||
                          design.devices.any((d) => d.partId == p.id)),
                ))
                  _partCard(part),
                if (!widget.catalog.any(
                  (p) =>
                      _partFilter.matches(p) &&
                      (!_onlyInstalled ||
                          design.devices.any((d) => d.partId == p.id)),
                ))
                  const SizedBox(
                    width: 240,
                    child: Center(
                      child: Text('Nenhuma peça para este filtro.'),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (design.hasNeutralEarthLink)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Atenção: ligação N–PE desenhada. No TN-S, N e PE permanecem separados. '
              'Após separar PEN em N e PE, não os reúna. O desenho não aprova esta ligação.',
              style: TextStyle(
                color: Color(0xFF9A3412),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        const Text(
          'Estudo visual editável. A montagem não verifica as ligações elétricas automaticamente.',
          style: TextStyle(fontSize: 11, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _partCard(QdcPart part) {
    final device = QdcDevice(
      id: part.id,
      kind: kindForPart(part)!,
      position: Offset.zero,
      label: part.name,
      poles: partPoles(part),
      rating: part.id.startsWith('dps')
          ? '275 V'
          : part.id.contains('idr')
          ? '63 A'
          : 'DJ',
    );
    return SizedBox(
      width: 126,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('insert-${part.id}'),
          onTap: () {
            final id = design.add(part);
            setState(() {
              _selected = id;
              _mode = EditorMode.move;
            });
            _fit();
          },
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              children: [
                Expanded(
                  child: CustomPaint(
                    size: const Size(105, 95),
                    painter: DeviceThumbnailPainter(device),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  part.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Text(
                  '+ Inserir',
                  style: TextStyle(fontSize: 11, color: Color(0xFF1769E0)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
