import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:voltforge/features/projects/circuit_codec.dart';
import 'package:voltforge/features/projects/project_store.dart';
import 'package:voltforge/features/lessons/network_examples.dart';
import 'package:voltforge/features/simulation/domain/dc_solver.dart';

void main(){
  test('all guided examples match the DC solver',(){
    for(final e in networkExamples()){
      final s=const DcSolver().solve(e.circuit);
      expect(s.valid,isTrue,reason:e.title);
      final actual=e.title=='Power dissipation'?s.branches['r']!.power!:s.branches['b']!.current!.abs();
      expect(actual,closeTo(e.answer,1e-8),reason:e.title);
    }
  });
  test('versioned circuit JSON round trip preserves topology and values',(){
    for(final e in networkExamples()){
      final json=CircuitCodec.encode(e.circuit);
      expect(CircuitCodec.encode(CircuitCodec.decode(json)),json);
    }
  });
  test('invalid circuit JSON is rejected',(){
    expect(()=>CircuitCodec.decode('{"version":2,"parts":[],"wires":[]}'),throwsFormatException);
    expect(()=>CircuitCodec.decode('{"version":1,"parts":[],"wires":[{"id":"w","a":["missing",0],"b":["missing",1]}]}'),throwsFormatException);
    expect(()=>CircuitCodec.decode('{"version":1,"parts":[{"id":"r","type":"resistor","x":0,"y":0,"turns":0,"closed":false,"value":0}],"wires":[]}'),throwsFormatException);
  });
  test('local project survives reopening and can be deleted',()async{
    final dir=await Directory.systemTemp.createTemp('voltforge_test_');
    addTearDown(()=>dir.delete(recursive:true));
    final circuit=networkExamples().first.circuit;
    await ProjectStore(directory:dir).save('Test circuit',circuit);
    final store=ProjectStore(directory:dir), projects=await ProjectStore(directory:dir).list();
    expect(projects.single.name,'Test circuit');
    expect(CircuitCodec.encode(projects.single.circuit),CircuitCodec.encode(circuit));
    await store.remove(projects.single.id);
    expect(await store.list(),isEmpty);
  });
}
