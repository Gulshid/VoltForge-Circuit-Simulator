import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../domain/circuit.dart';
import 'editor_controller.dart';
import '../../simulation/domain/dc_solver.dart';
Offset offset(Point p)=>Offset(p.x,p.y);
Point point(Offset p)=>Point(p.dx,p.dy);
class CircuitPainter extends CustomPainter {
 final EditorState state; final ColorScheme colors; final Offset? preview;
 final SimulationResult? result;
 CircuitPainter(this.state,this.colors,this.preview,{this.result});
 @override void paint(Canvas canvas,Size size){
 final pen=Paint()..color=colors.onSurface..strokeWidth=2.5..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;
 if(state.grid){final dots=Paint()..color=colors.outline.withValues(alpha:.28);for(double x=0;x<size.width;x+=20){for(double y=0;y<size.height;y+=20){canvas.drawCircle(Offset(x,y),.8,dots);}}}
 for(final w in state.circuit.wires){final a=state.circuit.terminal(w.a),b=state.circuit.terminal(w.b);if(a==null||b==null)continue;pen.color=w.id==state.selected?colors.tertiary:colors.primary;final points=routeWire(a,b);final path=Path()..moveTo(a.x,a.y);for(final p in points.skip(1)){path.lineTo(p.x,p.y);}canvas.drawPath(path,pen);}
 if(state.pending!=null&&preview!=null){final a=state.circuit.terminal(state.pending!);if(a!=null){pen.color=colors.tertiary;final path=Path()..moveTo(a.x,a.y);for(final p in routeWire(a,point(preview!)).skip(1)){path.lineTo(p.x,p.y);}canvas.drawPath(path,pen);}}
 for(final p in state.circuit.parts){canvas.save();canvas.translate(p.position.x,p.position.y);canvas.rotate(p.turns*math.pi/2);if(p.id==state.selected){canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(-49,-28,98,56),const Radius.circular(8)),Paint()..color=colors.primary.withValues(alpha:.13));}final branch=result?.branches[p.id];
 if(p.type==PartType.bulb && (branch?.power??0)>1e-12){final glow=math.min(1.0,math.sqrt(branch!.power!.abs()/2));canvas.drawCircle(Offset.zero,24,Paint()..color=Colors.amber.withValues(alpha:glow*.65));}
 drawSymbol(canvas,p.type,colors.onSurface,p.closed);
 final current=branch?.current;
 if(current!=null&&current.abs()>1e-10){final d=current>0?1.0:-1.0;final arrow=Path()..moveTo(12*d,-27)..lineTo(-9*d,-33)..lineTo(-9*d,-21)..close();canvas.drawPath(arrow,Paint()..color=colors.tertiary);}
 canvas.restore();for(int i=0;i<p.terminalCount;i++){final t=TerminalRef(p.id,i);canvas.drawCircle(offset(p.terminal(i)),5,Paint()..color=t==state.pending?colors.tertiary:colors.primary);}
 if(result!=null){for(var i=0;i<p.terminalCount;i++){final n=result!.graph.nodes[TerminalRef(p.id,i)];final v=result!.nodeVoltages[n];if(v==null)continue;final text=TextPainter(text:TextSpan(text:'N${n!+1} ${v.toStringAsPrecision(3)}V',style:TextStyle(color:colors.tertiary,fontSize:9)),textDirection:TextDirection.ltr)..layout();text.paint(canvas,offset(p.terminal(i))+Offset(-text.width/2,-17));}}
 final label=TextPainter(text:TextSpan(text:p.type==PartType.switcher?(p.closed?'Closed':'Open'):p.type==PartType.ground?'GND':'${p.value.toStringAsFixed(p.value%1==0?0:1)} ${p.type.unit}',style:TextStyle(color:colors.onSurface,fontSize:11)),textDirection:TextDirection.ltr)..layout();label.paint(canvas,offset(p.position)+Offset(-label.width/2,p.turns.isOdd?49:29));}
 }
 @override bool shouldRepaint(CircuitPainter old)=>old.state!=state||old.colors!=colors||old.preview!=preview||old.result!=result;
}
void drawSymbol(Canvas c,PartType type,Color color,[bool closed=false]){final p=Paint()..color=color..strokeWidth=2.4..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeJoin=StrokeJoin.round;void line(double a,double b,double x,double y)=>c.drawLine(Offset(a,b),Offset(x,y),p);
 switch(type){case PartType.battery:line(-40,0,-7,0);line(-7,-17,-7,17);line(7,-10,7,10);line(7,0,40,0);line(-20,-20,-12,-20);line(-16,-24,-16,-16);break;
 case PartType.resistor:final path=Path()..moveTo(-40,0)..lineTo(-24,0);for(int i=0;i<7;i++){path.lineTo(-21+i*7,i.isEven?-10:10);}path.lineTo(24,0);path.lineTo(40,0);c.drawPath(path,p);break;
 case PartType.switcher:line(-40,0,-20,0);line(20,0,40,0);line(-20,0,20,closed?0:-19);c.drawCircle(const Offset(-20,0),3,p);c.drawCircle(const Offset(20,0),3,p);break;
 case PartType.bulb:line(-40,0,-18,0);line(18,0,40,0);c.drawCircle(Offset.zero,18,p);line(-12,-12,12,12);line(-12,12,12,-12);break;
 case PartType.ground:line(0,-40,0,-5);line(-19,-5,19,-5);line(-12,2,12,2);line(-5,9,5,9);break;}}
class SymbolIcon extends CustomPainter{final PartType type;final Color color;SymbolIcon(this.type,this.color);@override void paint(Canvas c,Size s){c.translate(s.width/2,s.height/2);c.scale(math.min(s.width/90,s.height/90));drawSymbol(c,type,color);}@override bool shouldRepaint(SymbolIcon old)=>old.type!=type||old.color!=color;}
