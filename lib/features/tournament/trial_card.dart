import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/tournament_repository.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';

/// Próbny turniej: losowe wyniki, żeby szybko obejrzeć całą apkę.
class TrialCard extends ConsumerStatefulWidget {
  const TrialCard({super.key, required this.state});

  final TournamentState state;

  @override
  ConsumerState<TrialCard> createState() => _TrialCardState();
}

class _TrialCardState extends ConsumerState<TrialCard> {
  bool _busy = false;

  Future<void> _simulate(int count) async {
    setState(() => _busy = true);
    await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run((r) => r.simulate(count, Random())),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.state.remaining;
    return SectionCard(
      title: 'PRÓBNY TURNIEJ',
      borderColor: Colors.orangeAccent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Nie trafi do historii. Usuniesz go w menu ⋮ na górnym pasku.',
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (left > 0) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: _busy ? null : () => _simulate(1),
                  child: const Text('SYMULUJ GRĘ'),
                ),
                if (left > 1)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _simulate(left - 1),
                    child: const Text('SYMULUJ WSZYSTKIE OPRÓCZ OSTATNIEJ'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
