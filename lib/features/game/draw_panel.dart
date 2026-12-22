import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../domain/draws.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';

/// Losowanie przed grą z animacją „maszyny losującej”.
class DrawPanel extends ConsumerStatefulWidget {
  const DrawPanel({
    super.key,
    required this.tournament,
    required this.game,
    required this.enabled,
  });

  final Tournament tournament;
  final TournamentGame game;
  final bool enabled;

  @override
  ConsumerState<DrawPanel> createState() => _DrawPanelState();
}

class _DrawPanelState extends ConsumerState<DrawPanel> {
  final _random = Random();
  Timer? _timer;
  int _tick = 0;

  /// Kto teraz losuje: 0 = wspólne, 1 / 2 = gracz, null = nikt.
  int? _rolling;

  DrawResult get _current => widget.game.draw;
  List<String> get _pool => widget.game.game.drawPool;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _start(DrawType type, int player) {
    if (_rolling != null) return;
    if (_pool.isEmpty) {
      showMessage(context, 'Pula losowania jest pusta – uzupełnij ją w grze.');
      return;
    }
    setState(() {
      _rolling = player;
      _tick = 0;
    });
    _timer = Timer.periodic(const Duration(milliseconds: 90), (timer) {
      if (_tick < 20) {
        setState(() => _tick++);
        return;
      }
      timer.cancel();
      unawaited(_finish(type, player));
    });
  }

  Future<void> _finish(DrawType type, int player) async {
    await guard(context, () async {
      final result = DrawEngine.draw(
        type: type,
        pool: _pool,
        current: _current,
        random: _random,
        player: player,
      );
      await ref
          .read(tournamentProvider.notifier)
          .run((r) => r.saveDraw(widget.game, result));
    });
    if (mounted) setState(() => _rolling = null);
  }

  /// Tekst w okienku: przewijane nazwy albo wynik.
  String _shown(String? value, int player) {
    final rolling = _rolling;
    if (rolling == null || (rolling != 0 && rolling != player)) {
      return value ?? '?';
    }
    return _pool[(_tick + player * 3) % _pool.length];
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.game.game.drawType;
    if (type == null) return const SizedBox.shrink();
    final label = widget.game.game.drawLabel;
    return SectionCard(
      title: label == null || label.isEmpty ? 'LOSOWANIE' : label,
      borderColor: AppColors.gold,
      child: switch (type) {
        DrawType.teamsReroll || DrawType.teamsFixed => _teams(type),
        DrawType.vsAssign => Column(
          children: [_sides(), const SizedBox(height: 12), _button(type, 0)],
        ),
        DrawType.general => Column(
          children: [
            _slot(_shown(_current.general, 0), AppColors.gold),
            const SizedBox(height: 12),
            _button(type, 0),
          ],
        ),
        DrawType.order => Column(
          children: [
            if (_current.order.isEmpty)
              _slot(_shown(null, 0), AppColors.gold)
            else
              for (final (index, name) in _current.order.indexed)
                Text(
                  '${index + 1}. $name',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            const SizedBox(height: 12),
            _button(type, 0),
          ],
        ),
      },
    );
  }

  Widget _sides() => Row(
    children: [
      for (final player in [1, 2])
        Expanded(
          child: Column(
            children: [
              Text(widget.tournament.nameOf(player)),
              _slot(
                _shown(_current.valueFor(player), player),
                widget.tournament.colorOf(player),
              ),
            ],
          ),
        ),
    ],
  );

  Widget _teams(DrawType type) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final player in [1, 2])
        Expanded(
          child: Column(
            children: [
              Text(widget.tournament.nameOf(player)),
              _slot(
                _shown(_current.valueFor(player), player),
                widget.tournament.colorOf(player),
              ),
              const SizedBox(height: 12),
              _button(type, player),
            ],
          ),
        ),
    ],
  );

  Widget _slot(String text, Color color) => Padding(
    padding: const EdgeInsets.all(8),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    ),
  );

  Widget _button(DrawType type, int player) {
    if (!widget.enabled) return const SizedBox.shrink();
    if (!DrawEngine.canDraw(type, _current, player: player)) {
      return const Text(
        'WYLOSOWANO',
        style: TextStyle(color: AppColors.textMuted),
      );
    }
    final again = type.perPlayer && _current.valueFor(player) != null;
    return FilledButton(
      onPressed: _rolling == null ? () => _start(type, player) : null,
      child: Text(again ? 'ZMIEŃ (1×)' : 'LOSUJ'),
    );
  }
}
