import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../domain/cards.dart';
import '../../domain/pilot_protocol.dart';
import '../../state/pilot_client.dart';
import '../../widgets/card_face.dart';
import '../../widgets/card_picker.dart';
import '../../widgets/common.dart';
import '../../widgets/show/card_view.dart';

/// Karty, które gracz może teraz zagrać: ręka z apki albo cała talia,
/// gdy gracie papierowymi kartkami.
List<SpecialCard> _available(
  List<SpecialCard> cards,
  CardsMode mode,
  PilotReply view,
) => switch (mode) {
  CardsMode.off => const [],
  CardsMode.paper => [
    for (final c in cards)
      if (c.active) c,
  ],
  CardsMode.app => [
    for (final id in view.hand)
      for (final c in cards)
        if (c.id == id) c,
  ],
};

/// Rywal zagrał kartę: Tarcza albo Lustro, póki jest czas.
class PilotReaction extends ConsumerWidget {
  const PilotReaction({
    super.key,
    required this.state,
    required this.game,
    required this.player,
    required this.view,
  });

  final TournamentState state;
  final TournamentGame game;
  final int player;
  final PilotReply view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = CardRules.pendingFor(player, game.plays);
    if (pending == null) return const SizedBox.shrink();
    final cards = ref.watch(cardsProvider).value ?? const <SpecialCard>[];
    // Dwie Tarcze na ręku to jeden przycisk.
    final reactions = {
      for (final c in _available(cards, state.tournament.cardsMode, view))
        if (c.isReaction) c.id: c,
    }.values;
    return SectionCard(
      key: ValueKey(pending.id),
      title: 'RYWAL ZAGRYWA KARTĘ!',
      borderColor: Colors.redAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            pending.card.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          Text(pending.card.description),
          const SizedBox(height: 12),
          const CountdownBar(),
          const SizedBox(height: 12),
          if (reactions.isEmpty)
            const Text(
              'Nie masz czym odpowiedzieć. Rywal tego nie wie.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          for (final c in reactions)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.all(20),
                ),
                onPressed: () => ref
                    .read(pilotClientProvider.notifier)
                    .send(PilotAction.card, value: c.id),
                icon: Icon(cardIcon(c)),
                label: Text(c.name.toUpperCase()),
              ),
            ),
        ],
      ),
    );
  }
}

/// Moje karty. Zakryte, dopóki gracz ich nie odsłoni.
class PilotCards extends ConsumerStatefulWidget {
  const PilotCards({
    super.key,
    required this.state,
    required this.game,
    required this.player,
    required this.view,
  });

  final TournamentState state;
  final TournamentGame game;
  final int player;
  final PilotReply view;

  @override
  ConsumerState<PilotCards> createState() => _PilotCardsState();
}

class _PilotCardsState extends ConsumerState<PilotCards> {
  bool _open = false;

  Future<void> _play(SpecialCard card) async {
    final choice = await confirmCard(
      context,
      card: card,
      game: widget.game,
      player: widget.player,
      tournament: widget.state.tournament,
    );
    if (choice == null || !mounted) return;
    setState(() => _open = false);
    ref
        .read(pilotClientProvider.notifier)
        .send(PilotAction.card, value: card.id, choice: choice.value);
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.state.tournament.cardsMode;
    if (mode == CardsMode.off) return const SizedBox.shrink();
    final cards = ref.watch(cardsProvider).value ?? const <SpecialCard>[];
    final mine = _available(cards, mode, widget.view);
    final seen = [
      for (final c in cards)
        if (widget.view.seen.contains(c.id)) c.name,
    ];
    final paper = mode == CardsMode.paper;
    return SectionCard(
      title: paper ? 'ZAGRAJ KARTKĘ' : 'MOJE KARTY (${mine.length})',
      trailing: TextButton.icon(
        onPressed: () => setState(() => _open = !_open),
        icon: Icon(_open ? Icons.visibility_off : Icons.visibility),
        label: Text(_open ? 'ZAKRYJ' : 'POKAŻ'),
      ),
      child: !_open
          ? Text(
              paper
                  ? 'Pokaż listę i wybierz kartkę, którą zagrywasz.'
                  : 'Zakryte, żeby rywal nie zajrzał.',
              style: const TextStyle(color: AppColors.textMuted),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (mine.isEmpty) const Text('Nie masz już kart.'),
                for (final c in mine)
                  CardTile(
                    card: c,
                    problem: _problem(c),
                    onTap: () => _play(c),
                  ),
                if (seen.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Szpieg: rywal ma ${seen.join(', ')}.',
                    style: const TextStyle(color: AppColors.gold),
                  ),
                ],
              ],
            ),
    );
  }

  String? _problem(SpecialCard card) => CardRules.problem(
    card: card,
    player: widget.player,
    drawType: widget.game.game.drawType,
    draw: widget.game.draw,
    plays: widget.game.plays,
    // Wybór następuje dopiero po dotknięciu karty.
    choice: '',
  );
}
