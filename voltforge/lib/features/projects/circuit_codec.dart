import 'dart:convert';
import '../editor/domain/circuit.dart';

class CircuitCodec {
  static String encode(Circuit c) => const JsonEncoder.withIndent('  ').convert({
    'version': 1,
    'parts': [for (final p in c.parts) {'id':p.id,'type':p.type.name,'x':p.position.x,'y':p.position.y,'turns':p.turns,'value':p.value,'closed':p.closed}],
    'wires': [for(final w in c.wires) {'id':w.id,'a':[w.a.partId,w.a.index],'b':[w.b.partId,w.b.index]}],
  });
  static Circuit decode(String source) {
    if(source.length>1000000) throw const FormatException('Circuit file too large');
    final j=jsonDecode(source);
    if(j is! Map || j['version']!=1 || j['parts'] is! List || j['wires'] is! List) throw const FormatException('Unsupported circuit format');
    final ps=j['parts'] as List, ws=j['wires'] as List;
    if(ps.length>300 || ws.length>1200) throw const FormatException('Circuit limit exceeded');
    final ids=<String>{};
    String id(dynamic v){if(v is! String || v.isEmpty || v.length>128 || !ids.add(v)) throw const FormatException('Invalid or duplicate ID');return v;}
    double number(dynamic v){if(v is! num || !v.isFinite) throw const FormatException('Invalid number');return v.toDouble();}
    final parts=<Part>[];
    for(final p in ps){
      if(p is! Map) throw const FormatException('Invalid part');
      final types=PartType.values.where((t)=>t.name==p['type']);
      if(types.isEmpty || p['turns'] is! int || p['closed'] is! bool) throw const FormatException('Invalid part properties');
      final t=types.first, v=number(p['value']), x=number(p['x']), y=number(p['y']);
      if(v<0 || ((t==PartType.resistor||t==PartType.bulb)&&v==0) || x.abs()>100000 || y.abs()>100000) throw const FormatException('Invalid component value or position');
      parts.add(Part(id:id(p['id']),type:t,position:Point(x,y),turns:(p['turns'] as int)%4,value:v,closed:p['closed'] as bool));
    }
    final c=Circuit(parts:parts), wires=<Wire>[];
    TerminalRef terminal(dynamic a){if(a is! List || a.length!=2 || a[0] is! String || a[1] is! int) throw const FormatException('Invalid terminal');final t=TerminalRef(a[0] as String,a[1] as int);if(c.terminal(t)==null) throw const FormatException('Missing terminal');return t;}
    for(final w in ws){if(w is! Map) throw const FormatException('Invalid wire');final a=terminal(w['a']), b=terminal(w['b']);if(a==b || wires.any((w)=>(w.a==a&&w.b==b)||(w.a==b&&w.b==a))) throw const FormatException('Duplicate or self wire');wires.add(Wire(id(w['id']),a,b));}
    return Circuit(parts:parts,wires:wires);
  }
}
