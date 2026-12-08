import 'dart:async';
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const SplashScreen({super.key, required this.onComplete});
  @override State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> {
  Timer? timer;
  @override void initState() {
    super.initState();
    timer = Timer(const Duration(milliseconds: 1300), () { if (mounted) widget.onComplete(); });
  }
  @override void dispose() { timer?.cancel(); super.dispose(); }
  @override Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(body: SafeArea(child: Center(child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 550),
      builder: (context, value, child) => Opacity(opacity: value, child: Transform.scale(scale: .94 + .06 * value, child: child)),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 88, height: 88, decoration: BoxDecoration(color: theme.colorScheme.primaryContainer, borderRadius: BorderRadius.circular(26)), child: Icon(Icons.electric_bolt_rounded, size: 48, color: theme.colorScheme.onPrimaryContainer)),
        const SizedBox(height: 20), Text('VoltForge', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8), const Text('Design. Connect. Simulate.'),
      ]),
    ))));
  }
}
