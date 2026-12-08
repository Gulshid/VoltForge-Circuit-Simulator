import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../editor/presentation/editor_controller.dart';
import '../simulation/presentation/simulation_provider.dart';
import 'network_examples.dart';
class LessonsScreen extends ConsumerStatefulWidget{
  final VoidCallback onOpen;
  const LessonsScreen({super.key,required this.onOpen});
  @override ConsumerState<LessonsScreen> createState()=>_LessonsScreenState();
}
class _LessonsScreenState extends ConsumerState<LessonsScreen>{
  final examples=networkExamples();final completed=<int>{};final answers=<int,String>{};final feedback=<int,String>{};
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Learning lab')),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text('Learn by building',style:Theme.of(context).textTheme.headlineSmall),Text('${completed.length} of ${examples.length} exercises completed this session'),const SizedBox(height:12),LinearProgressIndicator(value:completed.length/examples.length),const SizedBox(height:16),
    for(var i=0;i<examples.length;i++)Card(child:ExpansionTile(leading:Icon(completed.contains(i)?Icons.check_circle:Icons.science_outlined),title:Text(examples[i].title),children:[Padding(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[Text(examples[i].explanation),const SizedBox(height:12),Text(examples[i].question),const SizedBox(height:8),TextFormField(key:ValueKey(i),initialValue:answers[i],keyboardType:const TextInputType.numberWithOptions(decimal:true),onChanged:(v)=>answers[i]=v,decoration:const InputDecoration(labelText:'Your answer')),const SizedBox(height:8),FilledButton(onPressed:(){final v=double.tryParse(answers[i]??'');setState((){if(v!=null&&(v-examples[i].answer).abs()<0.001){completed.add(i);feedback[i]='Correct!';}else{feedback[i]='Not quite. Review the explanation and try again.';}});},child:const Text('Check answer')),if(feedback[i]!=null)Text(feedback[i]!),OutlinedButton.icon(onPressed:(){ref.read(editorProvider.notifier).load(examples[i].circuit);ref.read(liveSimulationProvider.notifier).start();widget.onOpen();},icon:const Icon(Icons.open_in_new),label:const Text('Open in simulator'))]))])),
  ]));
}
