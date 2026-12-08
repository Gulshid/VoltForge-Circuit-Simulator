import 'dart:math' as math;
enum PartType { battery, resistor, switcher, bulb, ground }
extension PartInfo on PartType {
  String get title => switch(this) { PartType.battery=>'Battery', PartType.resistor=>'Resistor', PartType.switcher=>'Switch', PartType.bulb=>'Bulb', PartType.ground=>'Ground' };
  double get initialValue => switch(this) { PartType.battery=>9, PartType.resistor=>100, PartType.bulb=>60, _=>0 };
  String get unit => this == PartType.battery ? 'V' : 'Ω';
}
class Point {
  final double x,y;
  const Point(this.x,this.y);
  Point operator +(Point p)=>Point(x+p.x,y+p.y);
  Point snap(double grid)=>Point((x/grid).round()*grid,(y/grid).round()*grid);
  Point rotate(int turns) { var a=turns*math.pi/2; return Point(x*math.cos(a)-y*math.sin(a),x*math.sin(a)+y*math.cos(a)); }
}
class TerminalRef {
  final String partId; final int index;
  const TerminalRef(this.partId,this.index);
  @override bool operator ==(Object other)=>other is TerminalRef && other.partId==partId && other.index==index;
  @override int get hashCode=>Object.hash(partId,index);
}
class Part {
  final String id; final PartType type; final Point position; final int turns; final double value; final bool closed;
  const Part({required this.id,required this.type,required this.position,this.turns=0,required this.value,this.closed=false});
  int get terminalCount=>type==PartType.ground?1:2;
  Point terminal(int i)=>position+ (type==PartType.ground?const Point(0,-40):Point(i==0?-40:40,0)).rotate(turns);
  Part copyWith({Point? position,int? turns,double? value,bool? closed})=>Part(id:id,type:type,position:position??this.position,turns:turns??this.turns,value:value??this.value,closed:closed??this.closed);
}
class Wire {
  final String id; final TerminalRef a,b;
  const Wire(this.id,this.a,this.b);
}
class Circuit {
  final List<Part> parts; final List<Wire> wires;
  Circuit({List<Part> parts=const [],List<Wire> wires=const []}):parts=List.unmodifiable(parts),wires=List.unmodifiable(wires);
  Part? part(String id){for(final p in parts){if(p.id==id)return p;}return null;}
  Point? terminal(TerminalRef ref){final p=part(ref.partId);return p==null||ref.index<0||ref.index>=p.terminalCount?null:p.terminal(ref.index);}
  Circuit copyWith({List<Part>? parts,List<Wire>? wires})=>Circuit(parts:parts??this.parts,wires:wires??this.wires);
}
List<Point> routeWire(Point a,Point b)=>[a,Point((a.x+b.x)/2,a.y),Point((a.x+b.x)/2,b.y),b];
