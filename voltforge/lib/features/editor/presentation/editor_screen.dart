import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/circuit.dart';
import 'editor_controller.dart';
import 'circuit_painter.dart';
import '../../simulation/presentation/simulation_provider.dart';
import '../../simulation/presentation/simulation_panel.dart';

class EditorScreen extends ConsumerStatefulWidget {
  const EditorScreen({super.key});
  @override
  ConsumerState<EditorScreen> createState() => _EditorScreenState();
}

class _EditorScreenState extends ConsumerState<EditorScreen> {
  final transform = TransformationController();
  Offset? preview, down, dragOrigin;
  String? dragging;
  bool moved = false;
  int pointers = 0;
  EditorController get ctrl => ref.read(editorProvider.notifier);
  Offset scene(Offset p) => transform.toScene(p);
  @override
  void dispose() {
    transform.dispose();
    super.dispose();
  }

  TerminalRef? terminalAt(Offset pos, EditorState s) {
    final radius = 14 / transform.value.getMaxScaleOnAxis();
    for (final p in s.circuit.parts.reversed) {
      for (int i = 0; i < p.terminalCount; i++) {
        if ((offset(p.terminal(i)) - pos).distance < radius)
          return TerminalRef(p.id, i);
      }
    }
    return null;
  }

  Part? partAt(Offset pos, EditorState s) {
    for (final p in s.circuit.parts.reversed) {
      final d = point(pos - offset(p.position)).rotate(-p.turns);
      if (d.x.abs() < 48 && d.y.abs() < 30) return p;
    }
    return null;
  }

  String? wireAt(Offset pos, EditorState s) {
    for (final w in s.circuit.wires.reversed) {
      final a = s.circuit.terminal(w.a), b = s.circuit.terminal(w.b);
      if (a == null || b == null) continue;
      final route = routeWire(a, b).map(offset).toList();
      for (int i = 0; i < route.length - 1; i++) {
        final start = route[i], d = route[i + 1] - start;
        final t = d.distanceSquared == 0
            ? 0.0
            : (((pos - start).dx * d.dx + (pos - start).dy * d.dy) /
                      d.distanceSquared)
                  .clamp(0.0, 1.0)
                  .toDouble();
        if ((pos - start - d * t).distance <
            10 / transform.value.getMaxScaleOnAxis())
          return w.id;
      }
    }
    return null;
  }

  void onDown(PointerDownEvent e) {
    pointers++;
    if (pointers > 1) {
      if (dragging != null) ctrl.endDrag();
      dragging = null;
      down = null;
      setState(() {});
      return;
    }
    final s = ref.read(editorProvider);
    down = e.localPosition;
    moved = false;
    final p = scene(e.localPosition);
    if (!s.wiring && s.placing == null && terminalAt(p, s) == null) {
      final part = partAt(p, s);
      if (part != null) {
        dragging = part.id;
        dragOrigin = offset(part.position);
        ctrl.beginDrag(part.id);
        setState(() {});
      }
    }
  }

  void onMove(PointerMoveEvent e) {
    if (pointers != 1 || down == null) return;
    if ((e.localPosition - down!).distance > 5) moved = true;
    final s = ref.read(editorProvider);
    if (dragging != null && moved) {
      ctrl.move(
        dragging!,
        point(dragOrigin! + scene(e.localPosition) - scene(down!)),
      );
    }
    if (s.pending != null) setState(() => preview = scene(e.localPosition));
  }

  void onUp(PointerUpEvent e) {
    pointers = (pointers - 1).clamp(0, 99).toInt();
    if (dragging != null) {
      ctrl.endDrag();
      dragging = null;
    } else if (down != null && !moved && pointers == 0) {
      final s = ref.read(editorProvider);
      final p = scene(e.localPosition);
      if (s.placing != null) {
        ctrl.add(s.placing!, point(p));
      } else if (s.wiring) {
        final t = terminalAt(p, s);
        if (t != null) {
          ctrl.connect(t);
          preview = p;
        }
      } else {
        ctrl.select(partAt(p, s)?.id ?? wireAt(p, s));
      }
    }
    down = null;
    setState(() {});
  }

  void reset() {
    transform.value = Matrix4.identity();
  }

  void zoom(double factor) {
    final current = transform.value.getMaxScaleOnAxis();
    final next = (current * factor).clamp(.35, 3.0).toDouble();
    transform.value = Matrix4.copy(transform.value)..scale(next / current);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(editorProvider);
    final result = ref.watch(dcResultProvider);
    final colors = Theme.of(context).colorScheme;
    final selected = s.circuit.part(s.selected ?? '');
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Circuit editor',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'VOLTFORGE / WORKSPACE',
              style: TextStyle(fontSize: 10, letterSpacing: 1.4),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: result == null ? 'Start simulation' : 'Stop simulation',
            onPressed: () => ref.read(liveSimulationProvider.notifier).toggle(),
            icon: Icon(
              result == null
                  ? Icons.play_circle_outline
                  : Icons.stop_circle_outlined,
              color: result == null ? null : colors.primary,
            ),
          ),
          IconButton(
            tooltip: 'Analysis and voltmeter',
            onPressed: () {
              ref.read(liveSimulationProvider.notifier).start();
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => const SimulationPanel(),
              );
            },
            icon: const Icon(Icons.analytics_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Undo',
                    onPressed: s.canUndo ? ctrl.undo : null,
                    icon: const Icon(Icons.undo),
                  ),
                  IconButton(
                    tooltip: 'Redo',
                    onPressed: s.canRedo ? ctrl.redo : null,
                    icon: const Icon(Icons.redo),
                  ),
                  FilterChip(
                    label: const Text('Wire'),
                    avatar: const Icon(Icons.polyline),
                    selected: s.wiring,
                    onSelected: (_) => ctrl.toggleWire(),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    label: const Text('Grid'),
                    selected: s.grid,
                    onSelected: (_) => ctrl.toggleGrid(),
                  ),
                  IconButton(
                    tooltip: 'Cancel tool',
                    onPressed: ctrl.cancel,
                    icon: const Icon(Icons.close),
                  ),
                  IconButton(
                    tooltip: 'Clear circuit',
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('Clear circuit?'),
                          content: const Text('You can undo this action.'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('Clear'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true && mounted) ctrl.clear();
                    },
                    icon: const Icon(Icons.delete_sweep_outlined),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: colors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      s.placing != null
                          ? 'Tap canvas to place ${s.placing!.title}'
                          : s.wiring
                          ? (s.pending == null
                                ? 'Tap the first terminal'
                                : 'Tap the destination terminal')
                          : 'Drag components • Pinch to zoom • Drag empty space to pan',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(
                        color: colors.surface,
                        child: Listener(
                          onPointerDown: onDown,
                          onPointerMove: onMove,
                          onPointerUp: onUp,
                          onPointerCancel: (_) {
                            pointers = 0;
                            down = null;
                            dragging = null;
                            ctrl.endDrag();
                            setState(() {});
                          },
                          child: InteractiveViewer(
                            transformationController: transform,
                            constrained: false,
                            minScale: .35,
                            maxScale: 3,
                            boundaryMargin: const EdgeInsets.all(500),
                            panEnabled:
                                dragging == null &&
                                s.placing == null &&
                                !s.wiring,
                            scaleEnabled: true,
                            child: RepaintBoundary(
                              child: CustomPaint(
                                size: const Size(1600, 1600),
                                painter: CircuitPainter(
                                  s,
                                  colors,
                                  preview,
                                  result: result,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Card(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Zoom out',
                              onPressed: () => zoom(.8),
                              icon: const Icon(Icons.remove),
                            ),
                            IconButton(
                              tooltip: 'Reset view',
                              onPressed: reset,
                              icon: const Icon(Icons.center_focus_strong),
                            ),
                            IconButton(
                              tooltip: 'Zoom in',
                              onPressed: () => zoom(1.25),
                              icon: const Icon(Icons.add),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Row(
                children: [
                  const Text(
                    'COMPONENT LIBRARY',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${s.circuit.parts.length} parts · ${s.circuit.wires.length} wires',
                    style: const TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 86,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final t in PartType.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Tooltip(
                        message: 'Place ${t.title}',
                        child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => ctrl.choose(t),
                        child: Container(
                          width: 78,
                          decoration: BoxDecoration(
                            color: s.placing == t
                                ? colors.primaryContainer
                                : colors.surface,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: s.placing == t
                                  ? colors.primary
                                  : colors.outlineVariant,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(58, 40),
                                painter: SymbolIcon(t, colors.primary),
                              ),
                              Text(
                                t.title,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ),
                      ),
                    ),
                ],
              ),
            ),
            if (s.selected != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Card(
                  child: Row(
                    children: [
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              selected?.type.title ?? 'Wire',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (result != null && selected != null)
                              Text(
                                reading(
                                  result.branches[selected.id]?.current,
                                  'A',
                                ),
                                style: const TextStyle(fontSize: 11),
                              ),
                          ],
                        ),
                      ),
                      if (selected?.type == PartType.switcher)
                        Switch(
                          value: selected!.closed,
                          onChanged: (v) =>
                              // ignore: unnecessary_non_null_assertion
                              ctrl.update(selected!.copyWith(closed: v)),
                        ),
                      if (selected != null) ...[
                        IconButton(
                          tooltip: 'Edit properties',
                          onPressed: () => inspect(selected),
                          icon: const Icon(Icons.tune),
                        ),
                        IconButton(
                          tooltip: 'Rotate',
                          onPressed: () => ctrl.update(
                            selected.copyWith(turns: (selected.turns + 1) % 4),
                          ),
                          icon: const Icon(Icons.rotate_right),
                        ),
                        IconButton(
                          tooltip: 'Duplicate',
                          onPressed: ctrl.duplicate,
                          icon: const Icon(Icons.copy),
                        ),
                      ],
                      IconButton(
                        tooltip: 'Delete',
                        onPressed: ctrl.remove,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> inspect(Part p) async {
    final value = TextEditingController(text: p.value.toString());
    bool closed = p.closed;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            24 + MediaQuery.viewInsetsOf(c).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${p.type.title} properties',
                style: Theme.of(c).textTheme.headlineSmall,
              ),
              const SizedBox(height: 16),
              if (p.type == PartType.switcher)
                SwitchListTile(
                  title: const Text('Closed'),
                  value: closed,
                  onChanged: (v) => set(() => closed = v),
                )
              else if (p.type != PartType.ground)
                TextField(
                  controller: value,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Value (${p.type.unit})',
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  final v = double.tryParse(value.text);
                  if (v == null ||
                      !v.isFinite ||
                      v < 0 ||
                      ((p.type == PartType.resistor ||
                              p.type == PartType.bulb) &&
                          v == 0)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Enter a valid component value'),
                      ),
                    );
                    return;
                  }
                  ctrl.update(p.copyWith(value: v, closed: closed));
                  Navigator.pop(c);
                },
                child: const Text('Apply changes'),
              ),
            ],
          ),
        ),
      ),
    );
    value.dispose();
  }
}
