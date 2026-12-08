import 'package:flutter_test/flutter_test.dart';
import 'package:voltforge/features/editor/domain/circuit.dart';
import 'package:voltforge/features/simulation/domain/dc_solver.dart';
import 'package:voltforge/features/simulation/domain/electrical_graph.dart';
Part part(String id,PartType type,double value,{bool closed=false})=>Part(id:id,type:type,position:const Point(0,0),value:value,closed:closed);
Wire wire(String a,int x,String b,int y)=>Wire('$a$x-$b$y',TerminalRef(a,x),TerminalRef(b,y));
void main(){
  const solver=DcSolver();
  final b=part('b',PartType.battery,9),r=part('r',PartType.resistor,3);
  test('9 V / 3 ohms = 3 A, source delivers power',(){final c=Circuit(parts:[b,r],wires:[wire('b',0,'r',0),wire('b',1,'r',1)]);final s=solver.solve(c);expect(s.valid,isTrue);expect(s.branches['r']!.current,closeTo(3,1e-9));expect(s.branches['b']!.power,closeTo(-27,1e-9));expect(s.measure(const TerminalRef('r',0),const TerminalRef('r',1)),closeTo(9,1e-9));});
  test('series resistors',(){final q=part('q',PartType.resistor,6);final s=solver.solve(Circuit(parts:[b,r,q],wires:[wire('b',0,'r',0),wire('r',1,'q',0),wire('q',1,'b',1)]));expect(s.branches['r']!.current,closeTo(1,1e-9));expect(s.branches['q']!.voltage,closeTo(6,1e-9));});
  test('parallel 6 ohm loads',(){final q=part('q',PartType.resistor,6),p=part('p',PartType.resistor,6);final s=solver.solve(Circuit(parts:[b,q,p],wires:[wire('b',0,'q',0),wire('b',0,'p',0),wire('b',1,'q',1),wire('b',1,'p',1)]));expect(s.graph.nodeCount,2);expect(s.branches['b']!.current,closeTo(-3,1e-9));expect(s.branches['q']!.current,closeTo(1.5,1e-9));});
  test('switch opens and closes bulb loop',(){for(final closed in [false,true]){final sw=part('s',PartType.switcher,0,closed:closed),lamp=part('l',PartType.bulb,9);final c=Circuit(parts:[b,sw,lamp],wires:[wire('b',0,'s',0),wire('s',1,'l',0),wire('l',1,'b',1)]);final s=solver.solve(c);expect(s.valid,isTrue);expect(s.branches['l']!.current,closeTo(closed?1:0,1e-9));expect(s.branches['l']!.power,closeTo(closed?9:0,1e-9));expect(ElectricalGraph.fromCircuit(c).nodeCount,closed?2:3);}});
  test('shorted battery is invalid',(){expect(solver.solve(Circuit(parts:[b],wires:[wire('b',0,'b',1)])).valid,isFalse);});
  test('conflicting parallel voltage sources',(){final q=part('q',PartType.battery,5);expect(solver.solve(Circuit(parts:[b,q],wires:[wire('b',0,'q',0),wire('b',1,'q',1)])).valid,isFalse);});
  test('floating probes undefined across islands',(){final s=solver.solve(Circuit(parts:[b,r]));expect(s.measure(const TerminalRef('b',0),const TerminalRef('r',0)),isNull);});
  test('invalid resistance',(){expect(solver.solve(Circuit(parts:[part('bad',PartType.resistor,0)])).valid,isFalse);});
  test('ground symbols share a node',(){final g=part('g',PartType.ground,0),h=part('h',PartType.ground,0);final graph=ElectricalGraph.fromCircuit(Circuit(parts:[g,h]));expect(graph.nodeCount,1);expect(graph.ground,0);});
}
