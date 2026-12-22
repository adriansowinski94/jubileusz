import 'package:flutter_test/flutter_test.dart';
import 'package:jubileusz/app/config_error_app.dart';
import 'package:jubileusz/widgets/rules_dialog.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Bez konfiguracji pokazuje komunikat', (tester) async {
    await tester.pumpWidget(const ConfigErrorApp());
    expect(find.textContaining('Brak konfiguracji'), findsOneWidget);
  });

  testWidgets('Zasady punktacji otwierają się i mają przykłady', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showRulesDialog(context),
              child: const Text('ZASADY'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('ZASADY'));
    await tester.pumpAndSettle();
    expect(find.text('Jokery'), findsOneWidget);
    expect(find.text('Wygrana z Jokerem'), findsOneWidget);
  });
}
