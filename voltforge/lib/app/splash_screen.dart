import 'dart:math' as math;
import 'package:flutter/material.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback onComplete;
  const SplashScreen({super.key, required this.onComplete});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) widget.onComplete();
      })..forward();
  }
  @override
  void dispose() { _controller.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF0B1928),
    body: Stack(fit: StackFit.expand, children: [
      const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(0, -.25), radius: .85, colors: [Color(0xFF164646), Color(0xFF0B1928)]))),
      const CustomPaint(painter: ForgeCircuitPattern()),
      SafeArea(child: AnimatedBuilder(animation: _controller, builder: (context, _) {
        final t = _controller.value;
        final reveal = Curves.easeOutCubic.transform((t * 2.4).clamp(0.0, 1.0).toDouble());
        return Stack(children: [
          Center(child: Padding(padding: const EdgeInsets.all(24), child: Opacity(opacity: reveal, child: Transform.translate(offset: Offset(0, 20 * (1 - reveal)), child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 112, height: 112, decoration: BoxDecoration(color: const Color(0xFF102F38), borderRadius: BorderRadius.circular(32), border: Border.all(color: const Color(0xFF5EEAD4).withOpacity(.5)), boxShadow: [BoxShadow(color: const Color(0xFF2DD4BF).withOpacity(.16), blurRadius: 35, spreadRadius: 4)]), child: CustomPaint(painter: _ForgeMark(t))),
            const SizedBox(height: 26),
            const Text('VoltForge', style: TextStyle(color: Colors.white, fontSize: 39, fontWeight: FontWeight.w800, letterSpacing: -1.5)),
            const SizedBox(height: 10),
            const Text('DESIGN  /  CONNECT  /  SIMULATE', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF99F6E4), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
          ]))))),
          Positioned(left: 24, right: 24, bottom: 28, child: Column(children: [
            SizedBox(width: 104, child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: t, minHeight: 3, backgroundColor: const Color(0xFF24434A), color: const Color(0xFF5EEAD4)))),
            const SizedBox(height: 14),
            const Text('OFFLINE CIRCUIT LAB', style: TextStyle(color: Color(0xFF94A3B8), fontSize: 10, letterSpacing: 2)),
          ])),
        ]);
      })),
    ]),
  );
}

class ForgeCircuitPattern extends CustomPainter {
  const ForgeCircuitPattern();
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF5EEAD4).withOpacity(.09)..strokeWidth = 1;
    for (double x = 12; x < size.width; x += 24) {
      for (double y = 12; y < size.height; y += 24) { canvas.drawCircle(Offset(x,y), .8, paint); }
    }
    final trace = Paint()..color = const Color(0xFF5EEAD4).withOpacity(.16)..style = PaintingStyle.stroke..strokeWidth = 1.4;
    for (int i = 0; i < 3; i++) {
      final d = i * 18.0;
      final path = Path()..moveTo(size.width, 28+d)..lineTo(size.width-48-d, 28+d)..lineTo(size.width-80-d, 60+d)..lineTo(size.width-80-d, 90+d);
      canvas.drawPath(path, trace);
      canvas.drawCircle(Offset(size.width-80-d,90+d), 3, trace);
      final lower = Path()..moveTo(0,size.height-28-d)..lineTo(48+d,size.height-28-d)..lineTo(80+d,size.height-60-d)..lineTo(80+d,size.height-90-d);
      canvas.drawPath(lower,trace);
    }
  }
  @override bool shouldRepaint(covariant ForgeCircuitPattern oldDelegate) => false;
}

class _ForgeMark extends CustomPainter {
  final double progress;
  const _ForgeMark(this.progress);
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save(); canvas.scale(size.width/112,size.height/112);
    final line = Paint()..color = const Color(0xFF99F6E4)..style = PaintingStyle.stroke..strokeWidth = 3..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final path = Path()..moveTo(30,47)..lineTo(30,26)..lineTo(82,26)..lineTo(82,46)..lineTo(74,50)..lineTo(90,56)..lineTo(74,62)..lineTo(82,66)..lineTo(82,86)..lineTo(30,86)..lineTo(30,64);
    canvas.drawPath(path,line);
    canvas.drawLine(const Offset(18,48),const Offset(42,48),line);
    canvas.drawLine(const Offset(23,58),const Offset(37,58),line);
    final bolt = Path()..moveTo(60,39)..lineTo(44,59)..lineTo(55,59)..lineTo(50,75)..lineTo(68,53)..lineTo(57,53)..close();
    canvas.drawPath(bolt,Paint()..color=const Color(0xFF5EEAD4));
    final metric = path.computeMetrics().first;
    final pos = metric.getTangentForOffset(metric.length * math.min(1.0, progress))?.position;
    if(pos != null) canvas.drawCircle(pos,4,Paint()..color=Colors.white);
    canvas.restore();
  }
  @override bool shouldRepaint(covariant _ForgeMark oldDelegate) => oldDelegate.progress != progress;
}
