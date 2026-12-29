import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/tournament_repository.dart';
import '../../domain/pace.dart';

/// Ile gracie, ile trwa jedna gra i o której skończycie.
class PaceBar extends StatefulWidget {
  const PaceBar({super.key, required this.state});

  final TournamentState state;

  @override
  State<PaceBar> createState() => _PaceBarState();
}

class _PaceBarState extends State<PaceBar> {
  late final Timer _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(
      const Duration(seconds: 30),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pace = widget.state.pace(DateTime.now());
    final elapsed = pace.elapsed;
    final perGame = pace.perGame;
    final finish = pace.finish;
    final done = widget.state.remaining == 0;
    final parts = [
      if (elapsed != null) 'Gracie ${Pace.format(elapsed)}',
      if (perGame != null) 'gra trwa ok. ${Pace.format(perGame)}',
      if (finish != null)
        '${done ? 'koniec' : 'koniec ok.'} ${Pace.clock(finish.toLocal())}',
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        parts.join('   •   '),
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
      ),
    );
  }
}
