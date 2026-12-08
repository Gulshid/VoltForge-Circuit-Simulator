import '../editor/domain/circuit.dart';
class NetworkExample {
  final String title, explanation, question;final double answer;final Circuit circuit;
  const NetworkExample(this.title,this.explanation,this.question,this.answer,this.circuit);
}
Part _p(String id,PartType type,double x,double y,double value,{int turns=0,bool closed=false})=>Part(id:id,type:type,position:Point(x,y),value:value,turns:turns,closed:closed);
Wire _w(String a,int x,String b,int y)=>Wire('$a$x-$b$y',TerminalRef(a,x),TerminalRef(b,y));
List<NetworkExample> networkExamples(){
  final b=_p('b',PartType.battery,100,100,9),r=_p('r',PartType.resistor,260,100,3),s=_p('s',PartType.resistor,260,220,6),q=_p('q',PartType.resistor,100,220,6);
  return [
    NetworkExample('Ohm’s law','Current equals voltage divided by resistance.','What is the source current magnitude (A)?',3,Circuit(parts:[b,r],wires:[_w('b',0,'r',0),_w('b',1,'r',1)])),
    NetworkExample('Series resistors','Resistances add in series: 3 + 6 Ω.','What is the source current magnitude (A)?',1,Circuit(parts:[b,r,s],wires:[_w('b',0,'r',0),_w('r',1,'s',0),_w('s',1,'b',1)])),
    NetworkExample('Parallel resistors','Two 6 Ω resistors in parallel have equivalent resistance 3 Ω.','What is the source current magnitude (A)?',3,Circuit(parts:[b,s,q],wires:[_w('b',0,'s',0),_w('b',0,'q',0),_w('b',1,'s',1),_w('b',1,'q',1)])),
    NetworkExample('Series-parallel network','A 3 Ω resistor in series with two parallel 6 Ω resistors gives 6 Ω total.','What is the source current magnitude (A)?',1.5,Circuit(parts:[b,r,s,q],wires:[_w('b',0,'r',0),_w('r',1,'s',0),_w('r',1,'q',0),_w('s',1,'b',1),_w('q',1,'b',1)])),
    NetworkExample('Open switch','An open switch breaks the current path. Close it in the editor to observe the change.','What is the source current magnitude (A) before closing?',0,Circuit(parts:[b,r,_p('sw',PartType.switcher,180,220,0)],wires:[_w('b',0,'r',0),_w('r',1,'sw',0),_w('sw',1,'b',1)])),
    NetworkExample('Power dissipation','Power equals voltage times current. A 9 V source across 3 Ω produces 3 A.','What is the resistor power (W)?',27,Circuit(parts:[b,r],wires:[_w('b',0,'r',0),_w('b',1,'r',1)])),
  ];
}
