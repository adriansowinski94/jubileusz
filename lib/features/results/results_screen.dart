import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/errors.dart';
import '../../data/models.dart';
import '../../data/tournament_repository.dart';
import '../../domain/pot.dart';
import '../../domain/standings.dart';
import '../../services/save_file.dart';
import '../../services/tournament_csv.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/award_chip.dart';
import '../../widgets/common.dart';
import '../../widgets/score_board.dart';
import 'score_chart.dart';

/// Wyniki: mistrz, Królowie kategorii i tabela gier.
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(tournamentProvider);
    return AppPage(
      title: 'Wyniki',
      maxWidth: 900,
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(tournamentProvider),
        builder: (state) => state == null
            ? const Center(child: Text('Nie ma jeszcze turnieju.'))
            : ResultsBody(state: state),
      ),
    );
  }
}

/// Treść wyników: bieżącego turnieju albo z historii ([archived]).
class ResultsBody extends StatelessWidget {
  const ResultsBody({super.key, required this.state, this.archived = false});

  final TournamentState state;
  final bool archived;

  Future<void> _export(BuildContext context) async {
    var saved = false;
    final ok = await guard(context, () async {
      try {
        saved = await saveTournamentCsv(state);
      } catch (_) {
        throw const AppException(
          'Nie udało się zapisać pliku. Zamknij go w Excelu i spróbuj jeszcze raz.',
        );
      }
    });
    if (ok && saved && context.mounted) showMessage(context, 'Zapisano.');
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (state.tournament.finished)
          _Champion(state: state, archived: archived),
        ScoreBoard(state: state),
        if (state.playedCount > 1)
          SectionCard(
            title: 'PRZEBIEG TURNIEJU',
            child: ScoreChart(
              timeline: state.timeline,
              color1: state.tournament.color1,
              color2: state.tournament.color2,
            ),
          ),
        AwardsCard(tournament: state.tournament, awards: state.awards),
        if (state.standings.categories.isNotEmpty) _Kings(state: state),
        _GamesTable(state: state, archived: archived),
        if (canSaveFiles)
          Center(
            child: TextButton.icon(
              onPressed: () => _export(context),
              icon: const Icon(Icons.table_view),
              label: const Text('ZAPISZ DO EXCELA (CSV)'),
            ),
          ),
      ],
    );
  }
}

class _Champion extends StatelessWidget {
  const _Champion({required this.state, required this.archived});

  final TournamentState state;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final t = state.tournament;
    return SectionCard(
      borderColor: AppColors.gold,
      child: Column(
        children: [
          const Icon(Icons.emoji_events, size: 96, color: AppColors.gold),
          const Text(
            'MISTRZEM ZOSTAJE',
            style: TextStyle(letterSpacing: 4, color: AppColors.textMuted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              t.nameOf(t.winnerSide).toUpperCase(),
              style: const TextStyle(
                fontSize: 64,
                fontWeight: FontWeight.w900,
                color: AppColors.gold,
                shadows: [Shadow(color: AppColors.gold, blurRadius: 32)],
              ),
            ),
          ),
          Text(
            'Wygrana: ${PotRules.format(state.pot)}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          if (!archived) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => context.go('/mistrz'),
              child: const Text('FINAŁ I DYPLOM'),
            ),
          ],
        ],
      ),
    );
  }
}

class _Kings extends StatelessWidget {
  const _Kings({required this.state});

  final TournamentState state;

  @override
  Widget build(BuildContext context) {
    final t = state.tournament;
    return SectionCard(
      title: 'KRÓLOWIE KATEGORII',
      child: Column(
        children: [
          for (final CategoryRecord c in state.standings.categories)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(c.name)),
                  Text('${c.winsP1}:${c.winsP2}'),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: 96,
                    child: Text(
                      c.king == 0 ? 'remis' : t.nameOf(c.king),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.king == 0
                            ? AppColors.textMuted
                            : t.colorOf(c.king),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GamesTable extends StatelessWidget {
  const _GamesTable({required this.state, required this.archived});

  final TournamentState state;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'WSZYSTKIE GRY',
      child: Column(
        children: [
          for (final TournamentGame g in state.games)
            _GameRow(
              tournament: state.tournament,
              game: g,
              clickable: !archived,
            ),
        ],
      ),
    );
  }
}

class _GameRow extends StatelessWidget {
  const _GameRow({
    required this.tournament,
    required this.game,
    required this.clickable,
  });

  final Tournament tournament;
  final TournamentGame game;
  final bool clickable;

  @override
  Widget build(BuildContext context) {
    final winner = game.done ? game.winner : null;
    return InkWell(
      onTap: clickable ? () => context.go('/gra/${game.id}') : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(width: 32, child: Text('${game.orderNo}.')),
            Expanded(
              child: Text(game.game.shortName, overflow: TextOverflow.ellipsis),
            ),
            if (game.jokerP1)
              Icon(Icons.star, size: 16, color: tournament.color1),
            if (game.jokerP2)
              Icon(Icons.star, size: 16, color: tournament.color2),
            const SizedBox(width: 8),
            Text(game.done ? game.scoreLabel : ''),
            const SizedBox(width: 12),
            SizedBox(
              width: 104,
              child: Text(
                winner == null
                    ? '–'
                    : '${tournament.nameOf(winner)} '
                          '+${game.pointsP1 + game.pointsP2}',
                textAlign: TextAlign.end,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: winner == null
                      ? AppColors.textMuted
                      : tournament.colorOf(winner),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
