import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/player_palette.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';

/// Remis po ostatniej grze: dogrywka w wylosowanej grze spoza turnieju.
class TieBreakCard extends ConsumerWidget {
  const TieBreakCard({super.key, required this.state});

  final TournamentState state;

  Future<void> _draw(BuildContext context, WidgetRef ref) async {
    await guard(context, () async {
      final pool = await ref.read(gamesProvider.future);
      final game = await ref
          .read(tournamentProvider.notifier)
          .run((r) => r.addTieBreak(state, pool, Random()));
      if (context.mounted) {
        showMessage(context, 'Dogrywka: ${game.shortName}');
      }
    });
  }

  Future<void> _pick(BuildContext context, WidgetRef ref, int player) async {
    final name = state.tournament.nameOf(player);
    final ok = await confirm(
      context,
      title: 'Mistrzem zostaje $name?',
      message: 'Turniej zostanie zakończony.',
      action: 'TAK',
    );
    if (!ok || !context.mounted) return;
    await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run((r) => r.setChampion(state.tournament, player)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SectionCard(
      title: 'REMIS! POTRZEBNA DOGRYWKA',
      borderColor: AppColors.gold,
      child: Column(
        children: [
          FilledButton.icon(
            onPressed: () => _draw(context, ref),
            icon: const Icon(Icons.casino),
            label: const Text('LOSUJ DODATKOWĄ GRĘ'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Albo rozstrzygnijcie to po swojemu i wskażcie mistrza:',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            children: [
              for (final player in [1, 2])
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: state.tournament.colorOf(player),
                    foregroundColor: onColorFor(
                      state.tournament.colorOf(player),
                    ),
                  ),
                  onPressed: () => _pick(context, ref, player),
                  child: Text(state.tournament.nameOf(player)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
