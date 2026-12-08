import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voltforge/app/app.dart';
void main(){testWidgets('VoltForge home opens', (tester) async {await tester.pumpWidget(const ProviderScope(child:VoltForgeApp()));await tester.pumpAndSettle();expect(find.text('VoltForge'),findsOneWidget);expect(find.text('Open editor'),findsOneWidget);});}
