import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../editor/domain/circuit.dart';
import '../domain/dc_solver.dart';
class PowerChart extends StatelessWidget {
  final Circuit circuit; final SimulationResult result;
  const PowerChart({super.key,required this.circuit,required this.result});
  @override Widget build(BuildContext context){
    final entries=[for(final p in circuit.parts)if(result.branches[p.id]?.power!=null)(p,result.branches[p.id]!.power!)];
    final peak=entries.fold<double>(0,(a,e)=>math.max(a,e.$2.abs()));
    final colors=Theme.of(context).colorScheme;
    return Card(child:Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('Branch power',style:Theme.of(context).textTheme.titleLarge),const Text('Bar length = magnitude • negative = delivered • positive = absorbed'),const SizedBox(height:12),if(!result.valid)const Text('Analysis incomplete; chart may contain partial readings.'),if(entries.isEmpty)const Text('No defined power readings.'),for(final e in entries)Padding(padding:const EdgeInsets.symmetric(vertical:6),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('${e.$1.type.title} ${circuit.parts.indexOf(e.$1)+1} · ${e.$2.toStringAsPrecision(4)} W'),Semantics(label:'Power magnitude ${e.$2.abs()} watts',child:LinearProgressIndicator(value:peak==0?0:e.$2.abs()/peak,color:e.$2<0?colors.tertiary:colors.primary,minHeight:8))])),const SizedBox(height:8),Text('Net measured power: ${entries.fold<double>(0,(a,e)=>a+e.$2).toStringAsPrecision(4)} W')])));
  }
}
