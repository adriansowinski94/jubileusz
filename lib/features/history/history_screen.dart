import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../domain/rivalry.dart';
import '../../widgets/common.dart';
import '../results/results_screen.dart';

/// Wszystkie zakończone turnieje i bilans dwóch rywali.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return AppPage(
      title: 'Historia',
      maxWidth: 900,
      child: AsyncView(
        value: history,
        onRetry: () => ref.invalidate(historyProvider),
        builder: (all) => all.isEmpty
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tu pojawią się zakończone turnieje. Próbne się nie liczą.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Rivalry(tournaments: all),
                  for (final state in all) _TournamentRow(state: state),
                ],
              ),
      ),
    );
  }
}

/// Wyniki jednego turnieju z historii.
class HistoryDetailScreen extends ConsumerWidget {
  const HistoryDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(historyProvider);
    return AppPage(
      title: 'Wyniki',
      backTo: '/historia',
      maxWidth: 900,
      child: AsyncView(
        value: history,
        onRetry: () => ref.invalidate(historyProvider),
        builder: (all) {
          for (final state in all) {
            if (state.tournament.id == id) {
              return ResultsBody(state: state, archived: true);
            }
          }
          return const Center(child: Text('Nie ma już tego turnieju.'));
        },
      ),
    );
  }
}

class _TournamentRow extends StatelessWidget {
  const _TournamentRow({required this.state});

  final TournamentState state;

  @override
  Widget build(BuildContext context) {
    final t = state.tournament;
    final date = t.startedAt?.toLocal();
    return SectionCard(
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.emoji_events, color: t.colorOf(t.winnerSide)),
          title: Text(
            t.name,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            '${t.nameOf(t.winnerSide)}   •   '
            '${state.standings.p1}:${state.standings.p2}   •   '
            'gier: ${state.playedCount}'
            '${date == null ? '' : '   •   ${date.day}.${date.month}.${date.year}'}',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.go('/historia/${t.id}'),
        ),
      ),
    );
  }
}

/// Zbiorczy bilans. Imiona i kolory z najnowszego turnieju.
class _Rivalry extends StatelessWidget {
  const _Rivalry({required this.tournaments});

  final List<TournamentState> tournaments;

  RivalTournament _convert(TournamentState state, Tournament base) {
    // Gdyby gracze byli kiedyś zapisani w odwrotnej kolejności.
    final swapped = state.tournament.player1.id != base.player1.id;
    int side(int player) => swapped ? 3 - player : player;
    return RivalTournament(
      champion: side(state.tournament.winnerSide),
      games: [
        for (final g in state.playedInOrder)
          RivalGame(
            name: g.game.shortName,
            category: g.game.category?.name ?? 'Inne',
            winner: side(g.winner ?? 1),
            points: g.pointsP1 + g.pointsP2,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = tournaments.first.tournament;
    final stats = Rivalry.from([
      for (final state in tournaments.reversed) _convert(state, base),
    ]);
    return Column(
      children: [
        SectionCard(
          title: 'BILANS WSZECH CZASÓW',
          borderColor: AppColors.gold,
          child: Column(
            children: [
              _StatRow(
                base: base,
                label: '',
                left: base.player1.name,
                right: base.player2.name,
              ),
              for (final (label, (a, b)) in [
                ('Mistrzostwa', stats.titles),
                ('Wygrane gry', stats.games),
                ('Punkty', stats.points),
                ('Najdłuższa seria', stats.longestStreak),
              ])
                _StatRow(base: base, label: label, left: '$a', right: '$b'),
            ],
          ),
        ),
        SectionCard(
          title: 'KATEGORIE',
          child: Column(
            children: [
              for (final h in stats.byCategory)
                _StatRow(
                  base: base,
                  label: h.name,
                  left: '${h.winsP1}',
                  right: '${h.winsP2}',
                ),
            ],
          ),
        ),
        SectionCard(
          title: 'GRY',
          child: Column(
            children: [
              for (final h in stats.byGame)
                _StatRow(
                  base: base,
                  label: h.name,
                  left: '${h.winsP1}',
                  right: '${h.winsP2}',
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({
    required this.base,
    required this.label,
    required this.left,
    required this.right,
  });

  final Tournament base;
  final String label;
  final String left;
  final String right;

  Widget _side(String text, int player) => SizedBox(
    width: 96,
    child: Text(
      text,
      textAlign: player == 1 ? TextAlign.start : TextAlign.end,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        color: base.colorOf(player),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          _side(left, 1),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          _side(right, 2),
        ],
      ),
    );
  }
}
