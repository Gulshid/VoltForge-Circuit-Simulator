import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../domain/circuit.dart';
final editorProvider=NotifierProvider<EditorController,EditorState>(EditorController.new);
final simulationProvider=Provider<String>((ref)=>'DC solver arrives in Phase 4');
class EditorState {
 final Circuit circuit; final String? selected; final TerminalRef? pending; final bool wiring,grid; final PartType? placing; final bool canUndo,canRedo;
 EditorState(this.circuit,{this.selected,this.pending,this.wiring=false,this.grid=true,this.placing,this.canUndo=false,this.canRedo=false});
}
class EditorController extends Notifier<EditorState>{
 final _undo=<Circuit>[],_redo=<Circuit>[]; final _uuid=const Uuid(); Circuit? _dragStart;
 @override EditorState build()=>EditorState(Circuit());
 void _set({Circuit? circuit,String? selected,TerminalRef? pending,bool? wiring,bool? grid,PartType? placing}){state=EditorState(circuit??state.circuit,selected:selected,pending:pending,wiring:wiring??state.wiring,grid:grid??state.grid,placing:placing,canUndo:_undo.isNotEmpty,canRedo:_redo.isNotEmpty);}
 void _push(Circuit old){_undo.add(old);if(_undo.length>100)_undo.removeAt(0);_redo.clear();}
 void _commit(Circuit c,{String? selected}){_push(state.circuit);_set(circuit:c,selected:selected);}
 void choose(PartType t)=>_set(placing:t,wiring:false);
 void select(String? id)=>_set(selected:id);
 void toggleGrid()=>_set(grid:!state.grid,selected:state.selected,pending:state.pending,placing:state.placing);
 void toggleWire()=>_set(wiring:!state.wiring);
 void cancel()=>_set(wiring:false);
 Point _snap(Point p)=>state.grid?p.snap(20):p;
 void add(PartType t,Point p){final part=Part(id:_uuid.v4(),type:t,position:_snap(p),value:t.initialValue);_commit(state.circuit.copyWith(parts:[...state.circuit.parts,part]),selected:part.id);}
 void update(Part p)=>_commit(state.circuit.copyWith(parts:[for(final old in state.circuit.parts) if(old.id==p.id)p else old]),selected:p.id);
 void beginDrag(String id){_dragStart=state.circuit;select(id);}
 void move(String id,Point p){final part=state.circuit.part(id);if(part==null)return;_set(circuit:state.circuit.copyWith(parts:[for(final old in state.circuit.parts) if(old.id==id)part.copyWith(position:_snap(p)) else old]),selected:id);}
 void endDrag(){final old=_dragStart;_dragStart=null;if(old!=null&&old!=state.circuit){_push(old);_set(selected:state.selected);}}
 void connect(TerminalRef t){if(state.circuit.terminal(t)==null)return;final a=state.pending;if(a==null){_set(pending:t,wiring:true);return;}if(a==t){_set(wiring:true);return;}if(state.circuit.wires.any((w)=>(w.a==a&&w.b==t)||(w.b==a&&w.a==t))){_set(wiring:true);return;}_commit(state.circuit.copyWith(wires:[...state.circuit.wires,Wire(_uuid.v4(),a,t)]));}
 void remove(){final id=state.selected;if(id==null)return;_commit(state.circuit.copyWith(parts:state.circuit.parts.where((p)=>p.id!=id).toList(),wires:state.circuit.wires.where((w)=>w.id!=id&&w.a.partId!=id&&w.b.partId!=id).toList()));}
 void duplicate(){final p=state.circuit.part(state.selected??'');if(p==null)return;final q=Part(id:_uuid.v4(),type:p.type,position:p.position+const Point(40,40),turns:p.turns,value:p.value,closed:p.closed);_commit(state.circuit.copyWith(parts:[...state.circuit.parts,q]),selected:q.id);}
 void undo(){if(_undo.isEmpty)return;_redo.add(state.circuit);_set(circuit:_undo.removeLast(),wiring:false);}
 void redo(){if(_redo.isEmpty)return;_undo.add(state.circuit);_set(circuit:_redo.removeLast(),wiring:false);}
 void clear()=>_commit(Circuit());
}
