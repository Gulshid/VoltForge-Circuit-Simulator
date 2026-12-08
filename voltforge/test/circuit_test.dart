import 'package:flutter_test/flutter_test.dart';
import 'package:voltforge/features/editor/domain/circuit.dart';
void main(){test('grid snapping',(){final p=const Point(19,31).snap(20);expect(p.x,20);expect(p.y,40);});test('terminal follows rotation',(){final p=Part(id:'a',type:PartType.battery,position:const Point(100,100),value:9,turns:1);expect(p.terminal(0).x,closeTo(100,.001));expect(p.terminal(0).y,closeTo(60,.001));});test('orthogonal route',(){final r=routeWire(const Point(0,0),const Point(60,80));expect(r[1].x,r[2].x);expect(r[0].y,r[1].y);expect(r[2].y,r[3].y);});}
