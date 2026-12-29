import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/category_icons.dart';
import '../../data/models.dart';
import '../../data/tournament_repository.dart';
import '../../domain/pot.dart';
import '../../state/auth_providers.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/score_board.dart';
import '../../widgets/show/break_view.dart';
import 'halftime_card.dart';
import 'pace_card.dart';
import 'tie_break_card.dart';
import 'trial_card.dart';

/// Panel turnieju: wynik, następna gra i siatka wszystkich gier.
class TournamentScreen extends ConsumerWidget {
  const TournamentScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(tournamentProvider);
    final isHost = ref.watch(isHostProvider);
    final state = value.value;

    return AppPage(
      title: state?.tournament.name ?? 'Turniej',
      actions: [if (state != null && isHost) _TournamentMenu(state: state)],
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(tournamentProvider),
        builder: (current) => current == null
            ? const _NoTournament()
            : _TournamentBody(state: current, isHost: isHost),
      ),
    );
  }
}

class _NoTournament extends StatelessWidget {
  const _NoTournament();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Nie ma jeszcze turnieju.'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.go('/nowy'),
            child: const Text('NOWY TURNIEJ'),
          ),
        ],
      ),
    );
  }
}

class _TournamentBody extends StatelessWidget {
  const _TournamentBody({required this.state, required this.isHost});

  final TournamentState state;
  final bool isHost;

  @override
  Widget build(BuildContext context) {
    final next = state.next;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (!isHost) const ReadOnlyNotice(),
        if (isHost && state.tournament.isTest) TrialCard(state: state),
        ScoreBoard(state: state),
        PaceBar(state: state),
        if (state.tournament.finished) _ChampionCard(state: state),
        if (isHost && state.halftimePending) HalftimeCard(state: state),
        if (isHost && state.remaining == 1) _BoostCard(state: state),
        if (isHost && state.allPlayed && !state.tournament.finished)
          TieBreakCard(state: state),
        if (next != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: FilledButton.icon(
              style: FilledButton.styleFrom(padding: const EdgeInsets.all(20)),
              onPressed: () => context.go('/gra/${next.id}'),
              icon: const Icon(Icons.play_arrow),
              label: Text(
                'NASTĘPNA GRA: ${next.game.shortName}',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 200,
            mainAxisExtent: 116,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          itemCount: state.games.length,
          itemBuilder: (context, index) =>
              _GameTile(game: state.games[index], tournament: state.tournament),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({required this.game, required this.tournament});

  final TournamentGame game;
  final Tournament tournament;

  @override
  Widget build(BuildContext context) {
    final winner = game.winner;
    final color = game.done && winner != null
        ? tournament.colorOf(winner)
        : null;
    final points = game.pointsP1 + game.pointsP2;
    return Material(
      color: color == null
          ? AppColors.surfaceHigh
          : Color.alphaBlend(color.withValues(alpha: 0.18), AppColors.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color ?? AppColors.textMuted, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.go('/gra/${game.id}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '${game.orderNo}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Spacer(),
                  if (game.jokerP1)
                    Icon(Icons.star, size: 18, color: tournament.color1),
                  if (game.jokerP2)
                    Icon(Icons.star, size: 18, color: tournament.color2),
                  Icon(categoryIcon(game.game.category?.icon), size: 18),
                ],
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  game.game.shortName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                color == null
                    ? '${game.game.weight} pkt'
                    : '${tournament.nameOf(winner!)} +$points',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color ?? AppColors.textMuted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChampionCard extends StatelessWidget {
  const _ChampionCard({required this.state});

  final TournamentState state;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      borderColor: AppColors.gold,
      child: Column(
        children: [
          const Icon(Icons.emoji_events, size: 56, color: AppColors.gold),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'MISTRZ: '
              '${state.tournament.nameOf(state.tournament.winnerSide).toUpperCase()}',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w900,
                color: AppColors.gold,
              ),
            ),
          ),
          Text('Wygrana: ${PotRules.format(state.pot)}'),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => context.go('/mistrz'),
            child: const Text('FINAŁ I DYPLOM'),
          ),
        ],
      ),
    );
  }
}

/// Podbicie puli przed ostatnią grą.
class _BoostCard extends ConsumerStatefulWidget {
  const _BoostCard({required this.state});

  final TournamentState state;

  @override
  ConsumerState<_BoostCard> createState() => _BoostCardState();
}

class _BoostCardState extends ConsumerState<_BoostCard> {
  late double _value = widget.state.tournament.finalBoost;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'OSTATNIA GRA – PODBIJACIE PULĘ?',
      borderColor: AppColors.gold,
      child: Column(
        children: [
          Text(
            '×${_value.toStringAsFixed(1).replaceAll('.', ',')}',
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
          ),
          Slider(
            value: _value,
            min: PotRules.minBoost,
            max: PotRules.maxBoost,
            divisions: 10,
            onChanged: (v) => setState(() => _value = v),
            onChangeEnd: (v) => guard(
              context,
              () => ref
                  .read(tournamentProvider.notifier)
                  .run((r) => r.setFinalBoost(widget.state.tournament, v)),
            ),
          ),
        ],
      ),
    );
  }
}

enum _MenuAction { pause, undo, delete }

class _TournamentMenu extends ConsumerWidget {
  const _TournamentMenu({required this.state});

  final TournamentState state;

  Future<void> _undo(BuildContext context, WidgetRef ref) async {
    final last = state.lastPlayed;
    if (last == null) return;
    final ok = await confirm(
      context,
      title: 'Cofnąć ostatni wynik?',
      message:
          '${last.game.shortName} wróci do rozegrania, '
          'a Jokery z tej gry wrócą do graczy.',
      action: 'COFNIJ',
    );
    if (!ok || !context.mounted) return;
    await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run((r) => r.undo(state.tournament, last)),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await confirm(
      context,
      title: 'Usunąć turniej?',
      message:
          '„${state.tournament.name}” zniknie razem ze wszystkimi wynikami. '
          'Tego nie da się cofnąć.',
      action: 'USUŃ',
    );
    if (!ok || !context.mounted) return;
    final router = GoRouter.of(context);
    final done = await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run((r) => r.delete(state.tournament.id)),
    );
    if (done) router.go('/');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<_MenuAction>(
      tooltip: 'Menu turnieju',
      onSelected: (action) => switch (action) {
        _MenuAction.pause => askForBreak(context, ref),
        _MenuAction.undo => _undo(context, ref),
        _MenuAction.delete => _delete(context, ref),
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: _MenuAction.pause,
          child: Text('Przerwa z odliczaniem'),
        ),
        PopupMenuItem(
          value: _MenuAction.undo,
          enabled: state.lastPlayed != null,
          child: const Text('Cofnij ostatni wynik'),
        ),
        const PopupMenuItem(
          value: _MenuAction.delete,
          child: Text('Usuń turniej'),
        ),
      ],
    );
  }
}
