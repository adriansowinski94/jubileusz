import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../domain/media_names.dart';
import '../../state/break_controller.dart';
import '../../state/sound_player.dart';
import '../../state/tournament_controller.dart';

/// Przerwa na całym ekranie z odliczaniem do [end].
class BreakView extends ConsumerStatefulWidget {
  const BreakView({super.key, required this.end});

  final DateTime end;

  @override
  ConsumerState<BreakView> createState() => _BreakViewState();
}

class _BreakViewState extends ConsumerState<BreakView> {
  late final Timer _ticker;
  bool _over = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    if (!mounted) return;
    if (!_over && !DateTime.now().isBefore(widget.end)) {
      _over = true;
      unawaited(ref.read(soundPlayerProvider).effect(Sfx.start));
    }
    setState(() {});
  }

  @override
  void dispose() {
    _ticker.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left = widget.end.difference(DateTime.now());
    final seconds = left.isNegative ? 0 : (left.inMilliseconds / 1000).ceil();
    final state = ref.watch(tournamentProvider).value;
    final next = state?.next;
    final controller = ref.read(breakProvider.notifier);
    return Material(
      color: AppColors.background,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _over ? 'KONIEC PRZERWY!' : 'PRZERWA',
                  style: const TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 8,
                    color: AppColors.gold,
                  ),
                ),
                Text(
                  '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                  style: const TextStyle(
                    fontSize: 200,
                    height: 1.1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (state != null)
                  Text(
                    '${state.tournament.player1.name} ${state.standings.p1} : '
                    '${state.standings.p2} ${state.tournament.player2.name}',
                    style: const TextStyle(fontSize: 32),
                  ),
                if (next != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Następna gra: ${next.game.shortName}',
                      style: const TextStyle(
                        fontSize: 24,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                const SizedBox(height: 32),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    OutlinedButton(
                      onPressed: () =>
                          controller.extend(const Duration(minutes: 5)),
                      child: const Text('+5 MIN'),
                    ),
                    const SizedBox(width: 16),
                    FilledButton(
                      onPressed: controller.stop,
                      child: const Text('GRAMY DALEJ'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Pyta o długość przerwy i ją zaczyna.
Future<void> askForBreak(BuildContext context, WidgetRef ref) async {
  final minutes = await showDialog<int>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text('Ile przerwy?'),
      children: [
        for (final m in [5, 10, 15, 30, 45])
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(m),
            child: Text('$m minut'),
          ),
      ],
    ),
  );
  if (minutes == null || !context.mounted) return;
  ref.read(breakProvider.notifier).start(Duration(minutes: minutes));
}
