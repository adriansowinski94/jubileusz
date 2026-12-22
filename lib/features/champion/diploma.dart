import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/tournament_repository.dart';
import '../../domain/pot.dart';

/// Dyplom mistrza o stałych proporcjach A4 w poziomie.
class Diploma extends StatelessWidget {
  const Diploma({super.key, required this.state});

  static const size = Size(1122, 794);

  final TournamentState state;

  @override
  Widget build(BuildContext context) {
    final t = state.tournament;
    final winner = t.winnerSide;
    final loser = 3 - winner;
    final s = state.standings;
    final winnerPoints = winner == 1 ? s.p1 : s.p2;
    final loserPoints = winner == 1 ? s.p2 : s.p1;
    final kings = [
      for (final c in s.categories)
        if (c.king == winner) c.name,
    ];
    final played = state.playedInOrder;
    final date = played.isEmpty ? null : played.last.playedAt?.toLocal();
    const ink = Color(0xFF2A2115);
    const accent = Color(0xFF9A6B00);

    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBF0),
            border: Border.all(color: AppColors.gold, width: 14),
          ),
          child: Padding(
            padding: const EdgeInsets.all(40),
            child: DefaultTextStyle(
              style: const TextStyle(
                color: ink,
                fontSize: 24,
                fontFamily: 'Georgia',
              ),
              textAlign: TextAlign.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  const Icon(Icons.emoji_events, size: 96, color: accent),
                  const Text(
                    'DYPLOM MISTRZA',
                    style: TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 10,
                      color: accent,
                    ),
                  ),
                  const Text('otrzymuje'),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      t.nameOf(winner),
                      style: const TextStyle(
                        fontSize: 96,
                        fontWeight: FontWeight.w900,
                        color: ink,
                      ),
                    ),
                  ),
                  Text(
                    'za zwycięstwo w turnieju „${t.name}”\n'
                    'nad graczem ${t.nameOf(loser)} '
                    'wynikiem $winnerPoints : $loserPoints',
                  ),
                  if (kings.isNotEmpty)
                    Text(
                      'Król kategorii: ${kings.join(', ')}',
                      style: const TextStyle(fontSize: 20, color: accent),
                    ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(date == null ? '' : _date(date)),
                      Text('Wygrana: ${PotRules.format(state.pot)}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.'
      '${d.month.toString().padLeft(2, '0')}.${d.year}';
}
