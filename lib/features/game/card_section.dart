import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../domain/cards.dart';
import '../../state/card_table.dart';
import '../../widgets/card_face.dart';
import '../../widgets/card_picker.dart';
import '../../widgets/common.dart';
import '../../widgets/show/card_view.dart';

/// Karty zagrane w tej grze. Konto turnieju może zagrać kartę także stąd,
/// gdy ktoś nie ma telefonu.
class CardSection extends ConsumerWidget {
  const CardSection({
    super.key,
    required this.tournament,
    required this.game,
    required this.canPlay,
  });

  final Tournament tournament;
  final TournamentGame game;
  final bool canPlay;

  Future<void> _play(BuildContext context, WidgetRef ref, int player) async {
    final card = await showDialog<SpecialCard>(
      context: context,
      builder: (context) => _DeckDialog(game: game, player: player),
    );
    if (card == null || !context.mounted) return;
    final choice = await confirmCard(
      context,
      card: card,
      game: game,
      player: player,
      tournament: tournament,
    );
    if (choice == null || !context.mounted) return;
    await guard(
      context,
      () => ref
          .read(cardTableProvider)
          .play(
            gameId: game.id,
            player: player,
            card: card,
            choice: choice.value,
          ),
    );
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    CardPlay play,
  ) async {
    final ok = await confirm(
      context,
      title: 'Cofnąć kartę?',
      message:
          '„${play.card.name}” wróci do gracza. '
          'Zmienione już losowanie zostanie, jakie jest.',
      action: 'COFNIJ',
    );
    if (!ok || !context.mounted) return;
    await guard(context, () => ref.read(cardTableProvider).remove(play));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (tournament.cardsMode == CardsMode.off) return const SizedBox.shrink();
    if (game.plays.isEmpty && !canPlay) return const SizedBox.shrink();
    return SectionCard(
      title: 'KARTY',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final p in game.plays)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                cardIcon(p.card),
                color: tournament.colorOf(p.player),
              ),
              title: Text('${tournament.nameOf(p.player)}: ${p.card.name}'),
              subtitle: Text(
                p.isReaction
                    ? p.card.description
                    : '${p.card.description}\n${cardOutcome(p, tournament)}',
              ),
              trailing: canPlay && !p.isReaction
                  ? IconButton(
                      icon: const Icon(Icons.undo),
                      tooltip: 'Cofnij kartę',
                      onPressed: () => _remove(context, ref, p),
                    )
                  : null,
            ),
          if (canPlay) ...[
            const Text(
              'Karty zagrywacie z telefonów. Bez telefonu:',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                for (final player in [1, 2])
                  OutlinedButton(
                    onPressed: () => _play(context, ref, player),
                    child: Text('${tournament.nameOf(player)} zagrywa'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Cała talia, a nie ręka gracza – ekran widzą obaj.
class _DeckDialog extends ConsumerWidget {
  const _DeckDialog({required this.game, required this.player});

  final TournamentGame game;
  final int player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider);
    return AlertDialog(
      title: const Text('Którą kartę?'),
      content: SizedBox(
        width: 480,
        height: 520,
        child: AsyncView(
          value: cards,
          onRetry: () => ref.invalidate(cardsProvider),
          builder: (all) => ListView(
            children: [
              for (final c in all)
                if (c.active)
                  CardTile(
                    card: c,
                    problem: CardRules.problem(
                      card: c,
                      player: player,
                      drawType: game.game.drawType,
                      draw: game.draw,
                      plays: game.plays,
                      choice: '',
                    ),
                    onTap: () => Navigator.of(context).pop(c),
                  ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ANULUJ'),
        ),
      ],
    );
  }
}
