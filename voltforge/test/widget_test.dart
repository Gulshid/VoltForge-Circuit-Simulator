import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voltforge/app/app.dart';
import 'package:voltforge/app/splash_screen.dart';
void main() {
  testWidgets('Splash opens the restored card dashboard', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: VoltForgeApp()));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('VoltForge'), findsOneWidget);
    expect(find.text('Open editor'), findsOneWidget);
    expect(find.text('New circuit'), findsOneWidget);
    await tester.tap(find.text('Open editor'));
    await tester.pumpAndSettle();
    expect(find.text('Circuit editor'), findsOneWidget);
    expect(find.text('Run'), findsOneWidget);
  });
}
