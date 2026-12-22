import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/tournament_repository.dart';
import '../../domain/draws.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';

/// Półmetek: ruletka dodatkowego Jokera.
class HalftimeCard extends ConsumerStatefulWidget {
  const HalftimeCard({super.key, required this.state});

  final TournamentState state;

  @override
  ConsumerState<HalftimeCard> createState() => _HalftimeCardState();
}

class _HalftimeCardState extends ConsumerState<HalftimeCard> {
  final _random = Random();
  Timer? _timer;
  int _tick = 0;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _label(HalftimePrize prize) => switch (prize) {
    HalftimePrize.p1 => widget.state.tournament.player1.name.toUpperCase(),
    HalftimePrize.p2 => widget.state.tournament.player2.name.toUpperCase(),
    HalftimePrize.both => 'OBAJ',
  };

  void _spin() {
    if (_timer != null) return;
    setState(() => _tick = 1);
    _timer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (_tick < 20) {
        setState(() => _tick++);
        return;
      }
      timer.cancel();
      unawaited(_finish());
    });
  }

  Future<void> _finish() async {
    final prize = HalftimePrize.draw(_random);
    final text = prize == HalftimePrize.both
        ? 'Obaj dostają dodatkowego Jokera!'
        : 'Dodatkowego Jokera dostaje ${_label(prize)}!';
    // Po zapisie ta karta znika, więc wynik pokazujemy na nawigatorze.
    final navigator = Navigator.of(context, rootNavigator: true);
    final ok = await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run((r) => r.saveHalftime(widget.state.tournament, prize)),
    );
    _timer = null;
    if (mounted) setState(() => _tick = 0);
    if (!ok || !navigator.mounted) return;
    final root = navigator.context;
    if (!root.mounted) return;
    await showDialog<void>(
      context: root,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.star, size: 56, color: AppColors.gold),
        title: Text(text, textAlign: TextAlign.center),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('GRAMY DALEJ'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final spinning = _tick > 0;
    const prizes = HalftimePrize.values;
    return SectionCard(
      title: 'PÓŁMETEK – RULETKA JOKERA',
      borderColor: AppColors.gold,
      child: Column(
        children: [
          Text(
            spinning ? _label(prizes[_tick % prizes.length]) : '?',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: AppColors.gold,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: spinning ? null : _spin,
            icon: const Icon(Icons.casino),
            label: const Text('LOSUJ JOKERA'),
          ),
        ],
      ),
    );
  }
}
