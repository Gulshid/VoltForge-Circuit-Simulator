import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import '../features/editor/presentation/editor_controller.dart';
import '../features/editor/presentation/editor_screen.dart';
import '../features/lessons/lessons_screen.dart';
import '../features/projects/projects_screen.dart';
import 'splash_screen.dart';

class VoltForgeApp extends StatefulWidget {
  const VoltForgeApp({super.key});
  @override
  State<VoltForgeApp> createState() => _VoltForgeAppState();
}
class _VoltForgeAppState extends State<VoltForgeApp> {
  ThemeMode mode = ThemeMode.system;
  bool ready = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false, title: 'VoltForge',
    theme: forgeTheme(Brightness.light), darkTheme: forgeTheme(Brightness.dark),
    themeMode: mode,
    home: ready ? Workspace(mode: mode, onTheme: (v) => setState(() => mode = v))
      : SplashScreen(onComplete: () { if (mounted) setState(() => ready = true); }),
  );
}
class Workspace extends ConsumerStatefulWidget {
  final ValueChanged<ThemeMode> onTheme;
  final ThemeMode mode;
  const Workspace({super.key, required this.onTheme, required this.mode});
  @override ConsumerState<Workspace> createState() => _WorkspaceState();
}
class _WorkspaceState extends ConsumerState<Workspace> {
  int index = 0;
  bool projectsVisited = false;
  void go(int value) => setState(() { index = value; if (value == 3) projectsVisited = true; });
  void open() => go(1);
  Future<void> newCircuit() async {
    final circuit = ref.read(editorProvider).circuit;
    if (circuit.parts.isNotEmpty || circuit.wires.isNotEmpty) {
      final confirmed = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: const Text('Start a new circuit?'),
        content: const Text('This replaces the current workspace. Save your circuit in Projects first if needed.'),
        actions: [TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Start new'))],
      ));
      if (!mounted || confirmed != true) return;
    }
    ref.read(editorProvider.notifier).clear(); open();
  }
  void settings() => showModalBottomSheet<void>(context: context, showDragHandle: true,
    builder: (c) => Consumer(builder: (context, ref, _) => SafeArea(child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
        ListTile(contentPadding: EdgeInsets.zero, title: const Text('Appearance'), trailing: DropdownButton<ThemeMode>(
          value: widget.mode, items: const [DropdownMenuItem(value: ThemeMode.system, child: Text('System')), DropdownMenuItem(value: ThemeMode.light, child: Text('Light')), DropdownMenuItem(value: ThemeMode.dark, child: Text('Dark'))],
          onChanged: (v) { if (v != null) { widget.onTheme(v); Navigator.pop(c); } },
        )),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Snap to grid'), value: ref.watch(editorProvider).grid, onChanged: (_) => ref.read(editorProvider.notifier).toggleGrid()),
        const Text('VoltForge is an idealized DC learning tool, not an electrical safety or engineering validation tool.'),
      ]),
    ))));
  @override Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Scaffold(
      body: IndexedStack(index: index, children: [
        SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
          Row(children: [Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(14)), child: Icon(Icons.electric_bolt_rounded, color: colors.onPrimaryContainer)), const SizedBox(width: 12), Text('VoltForge', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)), const Spacer(), IconButton(tooltip: 'Settings', onPressed: settings, icon: const Icon(Icons.settings_outlined))]),
          const SizedBox(height: 24),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(26),
              gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [Color(0xFF123F40), Color(0xFF0B1928)])),
            child: Stack(children: [
              const Positioned.fill(child: CustomPaint(painter: ForgeCircuitPattern())),
              Padding(padding: const EdgeInsets.all(24), child: Column(
                crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('YOUR DIGITAL ELECTRONICS LAB', style: TextStyle(color: Color(0xFF99F6E4), fontSize: 11, letterSpacing: 1.5, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 18),
                  const Text('Build circuits.\nExplore connections.', style: TextStyle(color: Colors.white, fontSize: 30, height: 1.15, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  const Text('Design, connect and simulate electrical circuits in your own offline workspace.', style: TextStyle(color: Color(0xFFCBD5E1), height: 1.5)),
                  const SizedBox(height: 24),
                  FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: const Color(0xFF99F6E4), foregroundColor: const Color(0xFF123F40)), onPressed: open, icon: const Icon(Icons.arrow_forward_rounded), label: const Text('Open editor')),
                ],
              )),
            ]),
          ),
          const SizedBox(height: 28),
          Text('Workspace', style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          _HomeCard(icon: Icons.add_box_outlined, title: 'New circuit', subtitle: 'Start with a blank canvas', onTap: newCircuit),
          _HomeCard(icon: Icons.school_outlined, title: 'Learn electronics', subtitle: 'Guided lessons and circuit examples', onTap: () => go(2)),
          _HomeCard(icon: Icons.folder_outlined, title: 'Saved projects', subtitle: 'Open and manage your circuits', onTap: () => go(3)),
          const SizedBox(height: 16),
          Row(children: [Icon(Icons.offline_bolt_outlined, color: colors.primary, size: 18), const SizedBox(width: 8), Expanded(child: Text('Offline workspace • Live DC analysis', style: theme.textTheme.bodySmall))]),
        ])),
        const EditorScreen(), LessonsScreen(onOpen: open),
        if (projectsVisited) ProjectsScreen(onOpen: open) else const SizedBox.shrink(),
      ]),
      bottomNavigationBar: NavigationBar(selectedIndex: index, onDestinationSelected: go, destinations: const [
        NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
        NavigationDestination(icon: Icon(Icons.edit_outlined), selectedIcon: Icon(Icons.edit_rounded), label: 'Editor'),
        NavigationDestination(icon: Icon(Icons.school_outlined), selectedIcon: Icon(Icons.school_rounded), label: 'Learn'),
        NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder_rounded), label: 'Projects'),
      ]),
    );
  }
}

class _HomeCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _HomeCard({required this.icon, required this.title, required this.subtitle, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        leading: Container(width: 48, height: 48, decoration: BoxDecoration(color: colors.primaryContainer, borderRadius: BorderRadius.circular(14)), child: Icon(icon, color: colors.onPrimaryContainer)),
        title: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}
