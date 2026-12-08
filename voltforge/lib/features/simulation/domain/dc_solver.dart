import 'dart:math' as math;
import '../../editor/domain/circuit.dart';
import 'electrical_graph.dart';

class BranchReading {
  final double? voltage, current, power;
  const BranchReading(this.voltage,this.current,this.power);
}
class SimulationResult {
  final ElectricalGraph graph;
  final Map<int,double> nodeVoltages;
  final Map<int,int> referenceByNode;
  final Map<String,BranchReading> branches;
  final List<String> warnings;
  final bool valid;
  SimulationResult(this.graph,Map<int,double> volts,Map<int,int> refs,
      Map<String,BranchReading> readings,List<String> issues,{required this.valid})
    :nodeVoltages=Map.unmodifiable(volts),referenceByNode=Map.unmodifiable(refs),
     branches=Map.unmodifiable(readings),warnings=List.unmodifiable(issues);
  double? measure(TerminalRef a,TerminalRef b) {
    final x=graph.nodes[a],y=graph.nodes[b];
    if(x==null||y==null||referenceByNode[x]==null||referenceByNode[x]!=referenceByNode[y])return null;
    final va=nodeVoltages[x],vb=nodeVoltages[y];return va==null||vb==null?null:va-vb;
  }
}

/// Modified nodal analysis, with a separate reference for every electrical island.
/// Positive branch current flows from terminal 0 to terminal 1.
class DcSolver {
  const DcSolver();
  SimulationResult solve(Circuit circuit) {
    final g=ElectricalGraph.fromCircuit(circuit);
    final warnings=[...g.warnings];
    final volts=<int,double>{}, refs=<int,int>{};
    final readings=<String,BranchReading>{};
    SimulationResult result(bool valid)=>SimulationResult(g,volts,refs,readings,warnings,valid:valid);
    if(circuit.parts.isEmpty){warnings.add('Add components to begin.');return result(false);}
    if(g.warnings.isNotEmpty)return result(false);
    if(g.nodeCount>300||circuit.parts.length>300){warnings.add('Circuit exceeds the 300-node / 300-component learning limit.');return result(false);}
    final active=<Part>[];
    final adjacency=List.generate(g.nodeCount,(_)=><int>{});
    for(final p in circuit.parts){
      if(p.type==PartType.ground||p.type==PartType.switcher)continue;
      if(!p.value.isFinite||(p.type==PartType.battery?p.value<0:p.value<=0)){
        warnings.add('Invalid ${p.type.title} value.');return result(false);
      }
      final a=g.node(p,0),b=g.node(p,1);
      if(p.type==PartType.battery&&a==b){warnings.add('Shorted voltage source: ${p.id}.');return result(false);}
      adjacency[a].add(b);adjacency[b].add(a);active.add(p);
    }
    final visited=<int>{};
    var valid=true;
    for(var start=0;start<g.nodeCount;start++){
      if(!visited.add(start))continue;
      final island=<int>[start];
      for(var i=0;i<island.length;i++){for(final n in adjacency[island[i]]){if(visited.add(n))island.add(n);}}
      final set=island.toSet();
      final parts=active.where((p)=>set.contains(g.node(p,0))).toList();
      final sources=parts.where((p)=>p.type==PartType.battery).toList();
      final reference=g.ground!=null&&set.contains(g.ground)?g.ground!:sources.isNotEmpty?g.node(sources.first,1):start;
      if(g.ground==null||!set.contains(g.ground))warnings.add('Island ${start+1}: local 0 V reference (not connected to explicit ground).');
      if(sources.isEmpty)warnings.add('Island ${start+1}: no voltage source.');
      final indices=<int,int>{};for(final n in island){if(n!=reference)indices[n]=indices.length;}
      final k=indices.length, size=k+sources.length;
      final m=List.generate(size,(_)=>List<double>.filled(size+1,0));
      void add(int? row,int? col,double v){if(row!=null&&col!=null)m[row][col]+=v;}
      for(final p in parts){
        final a=indices[g.node(p,0)],b=indices[g.node(p,1)];
        if(p.type==PartType.battery){final j=k+sources.indexOf(p);add(a,j,1);add(b,j,-1);add(j,a,1);add(j,b,-1);m[j][size]=p.value;}
        else {final conductance=1/p.value;add(a,a,conductance);add(b,b,conductance);add(a,b,-conductance);add(b,a,-conductance);}
      }
      final solution=_gauss(m);
      if(solution==null){warnings.add('Island ${start+1}: singular or conflicting ideal sources; no unique solution.');valid=false;continue;}
      volts[reference]=0;for(final n in island){refs[n]=reference;if(n!=reference)volts[n]=solution[indices[n]!];}
      for(final p in parts){final v=volts[g.node(p,0)]!-volts[g.node(p,1)]!;final i=p.type==PartType.battery?solution[k+sources.indexOf(p)]:v/p.value;readings[p.id]=BranchReading(v,i,v*i);}
    }
    double? difference(Part p){final a=g.node(p,0),b=g.node(p,1);if(refs[a]==null||refs[a]!=refs[b])return null;return volts[a]!-volts[b]!;}
    for(final p in circuit.parts){if(p.type==PartType.switcher){readings[p.id]=BranchReading(difference(p),p.closed?null:0,null);if(!p.closed)warnings.add('Open switch: no current through this branch.');}}
    if(circuit.parts.where((p)=>p.type==PartType.battery).isEmpty)warnings.add('No battery in circuit.');
    for(final p in active.where((p)=>p.type==PartType.battery)){final i=readings[p.id]?.current;if(i!=null&&i.abs()<1e-10&&p.value>0)warnings.add('Battery has no load current: check for open paths.');}
    return result(valid);
  }
  List<double>? _gauss(List<List<double>> m){
    final n=m.length;
    for(var col=0;col<n;col++){
      var pivot=col;var best=0.0;
      for(var r=col;r<n;r++){
        var scale=0.0;for(var j=col;j<n;j++){scale=math.max(scale,m[r][j].abs());}
        final score=scale==0?0.0:m[r][col].abs()/scale;
        if(score>best){best=score;pivot=r;}
      }
      if(best<1e-12||!best.isFinite)return null;
      final temp=m[col];m[col]=m[pivot];m[pivot]=temp;
      final d=m[col][col];for(var j=col;j<=n;j++){m[col][j]/=d;}
      for(var r=0;r<n;r++){if(r==col)continue;final f=m[r][col];if(f==0)continue;for(var j=col;j<=n;j++){m[r][j]-=f*m[col][j];}}
    }
    final x=[for(final row in m)row[n]];return x.every((v)=>v.isFinite)?x:null;
  }
}
