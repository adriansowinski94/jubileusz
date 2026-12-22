import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../domain/rules_text.dart';

/// Zasady punktacji – ze strony startowej i z paska każdego ekranu.
Future<void> showRulesDialog(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => Dialog(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 8, 0),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'ZASADY PUNKTACJI',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: 'Zamknij',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Flexible(child: SingleChildScrollView(child: RulesView())),
        ],
      ),
    ),
  ),
);

class RulesView extends StatelessWidget {
  const RulesView({super.key});

  static const _heading = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.gold,
  );

  @override
  Widget build(BuildContext context) {
    final sections = buildRules();
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (index, section) in sections.indexed) ...[
            const SizedBox(height: 16),
            Text(section.title, style: _heading),
            const SizedBox(height: 4),
            for (final line in section.lines)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('•  '),
                    Expanded(child: Text(line)),
                  ],
                ),
              ),
            // Przykłady od razu pod Jokerami, bo to najtrudniejsza część.
            if (index == 2) const _Examples(),
          ],
        ],
      ),
    );
  }
}

class _Examples extends StatelessWidget {
  const _Examples();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(child: Text('Przykład: gra za 2 pkt')),
              Text('Punkty'),
            ],
          ),
          const Divider(),
          for (final (label, points) in buildRulesExamples())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Row(
                children: [
                  Expanded(child: Text(label)),
                  Text(
                    '$points',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
