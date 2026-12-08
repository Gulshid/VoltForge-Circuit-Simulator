import 'power_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../editor/domain/circuit.dart';
import '../../editor/presentation/editor_controller.dart';
import 'simulation_provider.dart';

String reading(double? x,String unit)=>x==null?'—': '${x.abs()<1e-10?'0':x.toStringAsPrecision(4)} $unit';
class SimulationPanel extends ConsumerStatefulWidget {
  const SimulationPanel({super.key});
  @override ConsumerState<SimulationPanel> createState()=>_SimulationPanelState();
}
class _SimulationPanelState extends ConsumerState<SimulationPanel>{
  TerminalRef? red,black;
  @override Widget build(BuildContext context){
    final circuit=ref.watch(editorProvider).circuit;
    final result=ref.watch(dcResultProvider);
    final colors=Theme.of(context).colorScheme;
    final terminals=[for(final p in circuit.parts)for(var i=0;i<p.terminalCount;i++)TerminalRef(p.id,i)];
    String terminalName(TerminalRef t){final p=circuit.part(t.partId)!;return '${p.type.title} ${circuit.parts.indexOf(p)+1} · ${t.index==0?'A':'B'}';}
    Widget probe(String label,TerminalRef? value,ValueChanged<TerminalRef?> onChange)=>DropdownButtonFormField<TerminalRef>(value:terminals.contains(value)?value:null,isExpanded:true,decoration:InputDecoration(labelText:label),items:[for(final t in terminals)DropdownMenuItem(value:t,child:Text(terminalName(t)))],onChanged:onChange);
    return SafeArea(child:FractionallySizedBox(heightFactor:.85,child:ListView(padding:const EdgeInsets.all(20),children:[
      Row(children:[Icon(Icons.bolt,color:colors.primary),const SizedBox(width:8),Expanded(child:Text('DC analysis',style:Theme.of(context).textTheme.headlineSmall)),Switch(value:result!=null,onChanged:(_)=>ref.read(liveSimulationProvider.notifier).toggle())]),
      const Text('Idealized DC • terminal A → B is positive current. Negative source power means delivered power.'),
      if(result==null)const Padding(padding:EdgeInsets.all(20),child:Text('Enable simulation to calculate circuit readings.')) else ...[
        Card(child:ListTile(leading:Icon(result.valid?Icons.analytics_outlined:Icons.warning_amber_rounded),title:Text(result.valid?'Analysis complete':'Analysis needs attention'),subtitle:Text('${result.graph.nodeCount} electrical nodes · ${result.branches.length} branch readings'))),
        if(result.warnings.isNotEmpty) ...[const SizedBox(height:10),Text('Diagnostics',style:Theme.of(context).textTheme.titleMedium),for(final warning in result.warnings)Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Text('• $warning'))],
        const SizedBox(height:18),Text('Virtual voltmeter',style:Theme.of(context).textTheme.titleLarge),const SizedBox(height:8),
        probe('Red probe (+)',red,(v)=>setState(()=>red=v)),const SizedBox(height:8),probe('Black probe (−)',black,(v)=>setState(()=>black=v)),
        Card(child:Padding(padding:const EdgeInsets.all(16),child:Text(reading(red==null||black==null?null:result.measure(red!,black!),'V'),style:Theme.of(context).textTheme.headlineMedium))),
        const Text('A dash indicates an undefined reading, including probes on different floating islands.'),
        const SizedBox(height:18),Text('Branch measurements',style:Theme.of(context).textTheme.titleLarge),
        for(final p in circuit.parts.where((p)=>p.type!=PartType.ground))Card(child:ListTile(title:Text('${p.type.title} ${circuit.parts.indexOf(p)+1}'),subtitle:Text('ΔV ${reading(result.branches[p.id]?.voltage,'V')}  •  I ${reading(result.branches[p.id]?.current,'A')}\nP ${reading(result.branches[p.id]?.power,'W')}'),trailing:p.type==PartType.switcher?Switch(value:p.closed,onChanged:(v)=>ref.read(editorProvider.notifier).update(p.copyWith(closed:v))):null)),
        PowerChart(circuit:circuit,result:result),
        const SizedBox(height:18),Text('Node potentials',style:Theme.of(context).textTheme.titleLarge),
        for(var n=0;n<result.graph.nodeCount;n++)ListTile(dense:true,title:Text('Node ${n+1}'),subtitle:Text('Reference: ${result.referenceByNode[n]==null?'undefined':'node ${result.referenceByNode[n]!+1}'}'),trailing:Text(reading(result.nodeVoltages[n],'V'))),
        const Text('Ideal wires and closed switches have zero voltage drop; their individual currents are not uniquely determined by this model.'),
      ]
    ])));
  }
}
