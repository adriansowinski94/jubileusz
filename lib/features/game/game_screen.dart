import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/category_icons.dart';
import '../../data/models.dart';
import '../../data/tournament_repository.dart';
import '../../domain/scoring.dart';
import '../../state/auth_providers.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import 'draw_panel.dart';
import 'result_editor.dart';

/// Jedna gra: losowanie, zasady, Jokery i wynik.
class GameScreen extends ConsumerWidget {
  const GameScreen({super.key, required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(tournamentProvider);
    final isHost = ref.watch(isHostProvider);
    final game = value.value?.gameById(gameId);

    return AppPage(
      title: game == null
          ? 'Gra'
          : 'Gra ${game.orderNo} z ${value.value?.games.length ?? 0}',
      backTo: '/turniej',
      maxWidth: 800,
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(tournamentProvider),
        builder: (state) => state == null || game == null
            ? const Center(child: Text('Nie ma takiej gry w turnieju.'))
            : _GameBody(
                key: ValueKey(gameId),
                state: state,
                game: game,
                isHost: isHost,
              ),
      ),
    );
  }
}

class _GameBody extends StatefulWidget {
  const _GameBody({
    super.key,
    required this.state,
    required this.game,
    required this.isHost,
  });

  final TournamentState state;
  final TournamentGame game;
  final bool isHost;

  @override
  State<_GameBody> createState() => _GameBodyState();
}

class _GameBodyState extends State<_GameBody> {
  bool _correcting = false;

  @override
  Widget build(BuildContext context) {
    final t = widget.state.tournament;
    final tg = widget.game;
    final game = tg.game;
    final editing = widget.isHost && (!tg.done || _correcting);
    final favorite = tg.favorite;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          game.name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Chip(
              avatar: Icon(categoryIcon(game.category?.icon), size: 18),
              label: Text(game.category?.name ?? 'Inne'),
            ),
            Chip(label: Text('${game.weight} pkt')),
            Chip(
              label: Text(
                favorite.side == 0
                    ? 'Bez faworyta'
                    : 'Faworyt: ${favorite.label(t.player1.name, t.player2.name)}',
                style: TextStyle(
                  color: favorite.side == 0 ? null : t.colorOf(favorite.side),
                ),
              ),
            ),
          ],
        ),
        if (game.rules.isNotEmpty || game.components.isNotEmpty)
          SectionCard(
            title: 'ZASADY',
            child: Text(
              [
                if (game.rules.isNotEmpty) game.rules,
                if (game.components.isNotEmpty)
                  'Gry: ${game.components.join(', ')}.',
              ].join('\n\n'),
            ),
          ),
        if (game.drawType != null)
          DrawPanel(
            tournament: t,
            game: tg,
            enabled: widget.isHost && !tg.done,
          ),
        if (tg.done && !_correcting)
          _ResultCard(
            tournament: t,
            game: tg,
            onCorrect: widget.isHost
                ? () => setState(() => _correcting = true)
                : null,
          )
        else if (editing) ...[
          _JokerCard(state: widget.state, game: tg),
          ResultEditor(
            tournament: t,
            game: tg,
            onSaved: () {
              if (!mounted) return;
              if (_correcting) {
                setState(() => _correcting = false);
              } else {
                context.go('/turniej');
              }
            },
          ),
        ] else
          const ReadOnlyNotice(),
      ],
    );
  }
}

/// Zgłaszanie Jokerów przed grą.
class _JokerCard extends ConsumerWidget {
  const _JokerCard({required this.state, required this.game});

  final TournamentState state;
  final TournamentGame game;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = state.tournament;
    return SectionCard(
      title: 'JOKERY',
      child: Column(
        children: [
          for (final player in [1, 2])
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: game.jokerOf(player),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      t.nameOf(player),
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: t.colorOf(player),
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  JokerDots(
                    left: state.jokersLeft(player),
                    total: state.jokersTotal(player),
                    color: t.colorOf(player),
                  ),
                ],
              ),
              subtitle: Text(
                game.jokerOf(player)
                    ? 'Zagrany w tej grze'
                    : state.jokersLeft(player) == 0
                    ? 'Brak Jokerów'
                    : 'Wygrana ×2, przegrana: +1 dla rywala',
              ),
              onChanged: game.jokerOf(player) || state.jokersLeft(player) > 0
                  ? (value) => guard(
                      context,
                      () => ref
                          .read(tournamentProvider.notifier)
                          .run((r) => r.setJoker(game, player, value)),
                    )
                  : null,
            ),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.tournament,
    required this.game,
    required this.onCorrect,
  });

  final Tournament tournament;
  final TournamentGame game;
  final VoidCallback? onCorrect;

  @override
  Widget build(BuildContext context) {
    final winner = game.winner ?? 1;
    final color = tournament.colorOf(winner);
    final correct = onCorrect;
    return SectionCard(
      borderColor: color,
      child: Column(
        children: [
          Text(
            'WYGRYWA ${tournament.nameOf(winner).toUpperCase()}',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          if (game.scoreLabel.isNotEmpty)
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                game.scoreLabel,
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          Text('+${game.pointsP1 + game.pointsP2} pkt'),
          for (final bonus in game.bonuses)
            Text(
              ScoringRules.bonusLabel(bonus),
              style: const TextStyle(color: AppColors.textMuted),
            ),
          if (correct != null)
            TextButton.icon(
              onPressed: correct,
              icon: const Icon(Icons.edit),
              label: const Text('POPRAW WYNIK'),
            ),
        ],
      ),
    );
  }
}
