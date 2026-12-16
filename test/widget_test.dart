import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hortigen_app/main.dart';

void main() {
  testWidgets('Renderiza pantalla inicial HORTIGEN', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: HortigenApp()));
    expect(find.text('HORTIGEN'), findsOneWidget);
  });
}