import '../../editor/domain/circuit.dart';

/// Wires and closed switches are ideal connections. All ground symbols share a node.
class ElectricalGraph {
  final Map<TerminalRef, int> nodes;
  final List<String> warnings;
  final int nodeCount;
  final int? ground;
  ElectricalGraph._(Map<TerminalRef,int> n, List<String> w, this.nodeCount, this.ground)
      : nodes = Map.unmodifiable(n), warnings = List.unmodifiable(w);
  int node(Part p, int i) => nodes[TerminalRef(p.id,i)]!;
  factory ElectricalGraph.fromCircuit(Circuit circuit) {
    final parent = <TerminalRef,TerminalRef>{};
    final warnings = <String>[];
    for (final p in circuit.parts) {
      for (var i=0;i<p.terminalCount;i++) {
        final t=TerminalRef(p.id,i); parent[t]=t;
      }
    }
    TerminalRef root(TerminalRef t) {
      var r=t;
      while(parent[r]!=r) {r=parent[r]!;}
      while(t!=r) {final next=parent[t]!;parent[t]=r;t=next;}
      return r;
    }
    void join(TerminalRef a, TerminalRef b) {parent[root(a)]=root(b);}
    for(final w in circuit.wires) {
      if(!parent.containsKey(w.a)||!parent.containsKey(w.b)) {
        warnings.add('Invalid wire endpoint: ${w.id}');continue;
      }
      join(w.a,w.b);
    }
    TerminalRef? g;
    for(final p in circuit.parts) {
      if(p.type==PartType.switcher&&p.closed) {join(TerminalRef(p.id,0),TerminalRef(p.id,1));}
      if(p.type==PartType.ground) {final t=TerminalRef(p.id,0);if(g!=null)join(g,t);g=t;}
    }
    final ids=<TerminalRef,int>{};
    final nodes=<TerminalRef,int>{};
    if(g!=null)ids[root(g)]=0;
    for(final t in parent.keys) {nodes[t]=ids.putIfAbsent(root(t),()=>ids.length);}
    return ElectricalGraph._(nodes,warnings,ids.length,g==null?null:0);
  }
}
