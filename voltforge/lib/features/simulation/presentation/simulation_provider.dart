import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../editor/presentation/editor_controller.dart';
import '../domain/dc_solver.dart';

final liveSimulationProvider = NotifierProvider<LiveSimulation,bool>(LiveSimulation.new);
class LiveSimulation extends Notifier<bool> {
  @override bool build()=>false;
  void toggle()=>state=!state;
  void start()=>state=true;
}
final dcResultProvider=Provider<SimulationResult?>((ref){
  if(!ref.watch(liveSimulationProvider))return null;
  final circuit=ref.watch(editorProvider.select((s)=>s.circuit));
  return const DcSolver().solve(circuit);
});
