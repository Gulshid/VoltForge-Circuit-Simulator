import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../editor/presentation/editor_controller.dart';
import 'circuit_codec.dart';
import 'project_store.dart';

class ProjectsScreen extends ConsumerStatefulWidget {
  final VoidCallback onOpen;
  const ProjectsScreen({super.key,required this.onOpen});
  @override ConsumerState<ProjectsScreen> createState()=>_ProjectsScreenState();
}
class _ProjectsScreenState extends ConsumerState<ProjectsScreen>{
  final store=const ProjectStore();
  Future<List<SavedProject>>? projects;
  bool busy=false;
  void refresh()=>setState(()=>projects=store.list());
  @override void initState(){super.initState();projects=store.list();}
  Future<void> action(Future<void> Function() work) async {
    if(busy)return;setState(()=>busy=true);
    try{await work();}catch(e){if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Project operation failed: $e')));}
    finally{if(mounted)setState(()=>busy=false);}
  }
  Future<String?> prompt(String title,{bool json=false}) async {
    String value='';
    return showDialog<String>(context:context,builder:(c)=>AlertDialog(title:Text(title),content:TextField(autofocus:true,maxLines:json?8:1,onChanged:(v)=>value=v,decoration:InputDecoration(hintText:json?'Paste version 1 circuit JSON':'Project name')),actions:[TextButton(onPressed:()=>Navigator.pop(c),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,value.trim()),child:const Text('Continue'))]));
  }
  @override Widget build(BuildContext context)=>Scaffold(appBar:AppBar(title:const Text('Projects'),actions:[IconButton(tooltip:'Refresh projects',onPressed:busy?null:refresh,icon:const Icon(Icons.refresh))]),body:ListView(padding:const EdgeInsets.all(16),children:[
    Text('Your offline library',style:Theme.of(context).textTheme.headlineSmall),const Text('Save a snapshot of the current circuit or exchange versioned JSON.'),const SizedBox(height:16),
    FilledButton.icon(onPressed:busy?null:()=>action(() async {final name=await prompt('Save circuit');if(name==null||name.isEmpty||!mounted)return;await store.save(name,ref.read(editorProvider).circuit);if(mounted)refresh();}),icon:const Icon(Icons.save_outlined),label:const Text('Save current circuit')),
    OutlinedButton.icon(onPressed:busy?null:()=>action(() async {final raw=await prompt('Import circuit',json:true);if(raw==null||!mounted)return;final c=CircuitCodec.decode(raw);ref.read(editorProvider.notifier).load(c);widget.onOpen();}),icon:const Icon(Icons.download_outlined),label:const Text('Import JSON')),
    OutlinedButton.icon(onPressed:busy?null:()=>action(() async {await Clipboard.setData(ClipboardData(text:CircuitCodec.encode(ref.read(editorProvider).circuit)));if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Circuit JSON copied')));}),icon:const Icon(Icons.copy),label:const Text('Copy circuit JSON')),
    if(busy)const LinearProgressIndicator(),const SizedBox(height:20),
    FutureBuilder<List<SavedProject>>(future:projects,builder:(context,s){if(s.connectionState!=ConnectionState.done)return const Center(child:CircularProgressIndicator());if(s.hasError)return Text('Unable to load projects: ${s.error}');final items=s.data??[];if(items.isEmpty)return const Card(child:Padding(padding:EdgeInsets.all(24),child:Text('No saved circuits yet. Save your first design above.')));return Column(children:[for(final p in items)Card(child:ListTile(leading:const Icon(Icons.folder_outlined),title:Text(p.name),subtitle:Text('${p.circuit.parts.length} components • ${p.circuit.wires.length} wires'),onTap:busy?null:(){ref.read(editorProvider.notifier).load(p.circuit);widget.onOpen();},trailing:IconButton(tooltip:'Delete saved project',onPressed:busy?null:()=>action(()async{final yes=await showDialog<bool>(context:context,builder:(c)=>AlertDialog(title:const Text('Delete snapshot?'),content:Text(p.name),actions:[TextButton(onPressed:()=>Navigator.pop(c,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(c,true),child:const Text('Delete'))]));if(yes==true){await store.remove(p.id);if(mounted)refresh();}}),icon:const Icon(Icons.delete_outline))))]);}),
  ]));
}
