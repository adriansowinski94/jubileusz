import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/player_palette.dart';
import '../../data/models.dart';
import '../../domain/result_rules.dart';
import '../../domain/scoring.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/number_stepper.dart';

/// Wpisywanie wyniku – wygląd zależy od rodzaju gry.
class ResultEditor extends ConsumerStatefulWidget {
  const ResultEditor({
    super.key,
    required this.tournament,
    required this.game,
    required this.onSaved,
  });

  final Tournament tournament;
  final TournamentGame game;
  final VoidCallback onSaved;

  @override
  ConsumerState<ResultEditor> createState() => _ResultEditorState();
}

class _ResultEditorState extends ConsumerState<ResultEditor> {
  final _text1 = TextEditingController();
  final _text2 = TextEditingController();
  int? _picked;
  late int _wins1;
  late int _wins2;
  late List<SubScore> _subs;
  bool _saving = false;

  Game get _game => widget.game.game;

  bool get _usesSubs =>
      _game.scoreType == ScoreType.aggregate && _game.components.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final g = widget.game;
    _text1.text = g.score1?.toString() ?? '';
    _text2.text = g.score2?.toString() ?? '';
    _wins1 = g.score1 ?? 0;
    _wins2 = g.score2 ?? 0;
    _picked = g.winner;
    _subs = g.subScores.isNotEmpty
        ? g.subScores
        : [for (final name in _game.components) SubScore(name, null)];
  }

  @override
  void dispose() {
    _text1.dispose();
    _text2.dispose();
    super.dispose();
  }

  ResultCheck get _check {
    final stepper = _game.scoreType == ScoreType.wins;
    final touched = _wins1 + _wins2 > 0;
    return ResultRules.evaluate(
      type: _game.scoreType,
      target: _game.scoreTarget,
      score1: stepper ? (touched ? _wins1 : null) : int.tryParse(_text1.text),
      score2: stepper ? (touched ? _wins2 : null) : int.tryParse(_text2.text),
      pickedWinner: _picked,
      subScores: _usesSubs ? _subs : const [],
    );
  }

  Future<void> _save(ResultCheck check) async {
    // Po zapisie edytor może zniknąć, zanim tu wrócimy.
    final onSaved = widget.onSaved;
    setState(() => _saving = true);
    final ok = await guard(
      context,
      () => ref
          .read(tournamentProvider.notifier)
          .run(
            (r) => r.saveResult(
              tournament: widget.tournament,
              game: widget.game,
              result: check,
              subScores: _usesSubs ? _subs : const [],
            ),
          ),
    );
    if (mounted) setState(() => _saving = false);
    if (ok) onSaved();
  }

  @override
  Widget build(BuildContext context) {
    final check = _check;
    return SectionCard(
      title: 'WYNIK',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _input(),
          const SizedBox(height: 16),
          _Preview(
            tournament: widget.tournament,
            game: widget.game,
            check: check,
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(padding: const EdgeInsets.all(18)),
            onPressed: check.canSave && !_saving ? () => _save(check) : null,
            child: Text(_saving ? 'ZAPISUJĘ…' : 'ZAPISZ WYNIK'),
          ),
        ],
      ),
    );
  }

  Widget _input() {
    if (_usesSubs) return _subInput();
    return switch (_game.scoreType) {
      ScoreType.single => _winnerButtons(),
      ScoreType.wins => _bothSides(_winsInput),
      _ => _bothSides(_numberInput),
    };
  }

  Widget _bothSides(Widget Function(int player) builder) => Row(
    children: [
      for (final player in [1, 2])
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                Text(
                  widget.tournament.nameOf(player),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: widget.tournament.colorOf(player),
                  ),
                ),
                const SizedBox(height: 8),
                FittedBox(fit: BoxFit.scaleDown, child: builder(player)),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _winsInput(int player) => NumberStepper(
    value: player == 1 ? _wins1 : _wins2,
    min: 0,
    max: _game.scoreTarget ?? 99,
    large: true,
    color: widget.tournament.colorOf(player),
    onChanged: (v) => setState(() {
      if (player == 1) {
        _wins1 = v;
      } else {
        _wins2 = v;
      }
    }),
  );

  Widget _numberInput(int player) => SizedBox(
    width: 160,
    child: TextField(
      controller: player == 1 ? _text1 : _text2,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(9),
      ],
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900),
      decoration: InputDecoration(
        border: const OutlineInputBorder(),
        hintText: _game.scoreType == ScoreType.place ? 'miejsce' : '0',
      ),
      onChanged: (_) => setState(() {}),
    ),
  );

  Widget _winnerButtons() => Row(
    children: [
      for (final player in [1, 2])
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: _WinnerChip(
              name: widget.tournament.nameOf(player),
              color: widget.tournament.colorOf(player),
              selected: _picked == player,
              onTap: () => setState(() => _picked = player),
            ),
          ),
        ),
    ],
  );

  Widget _subInput() {
    final tie = _check.isTie;
    return Column(
      children: [
        for (final (index, sub) in _subs.indexed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: Text(sub.name)),
                for (final player in [1, 2])
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _WinnerChip(
                      name: widget.tournament.nameOf(player),
                      color: widget.tournament.colorOf(player),
                      selected: sub.winner == player,
                      onTap: () =>
                          _setSub(index, sub.winner == player ? null : player),
                    ),
                  ),
              ],
            ),
          ),
        if (tie)
          OutlinedButton.icon(
            onPressed: () => setState(
              () => _subs = [..._subs, const SubScore('Dogrywka', null)],
            ),
            icon: const Icon(Icons.add),
            label: const Text('DODAJ DOGRYWKĘ'),
          ),
      ],
    );
  }

  void _setSub(int index, int? winner) => setState(() {
    _subs = [
      for (final (i, s) in _subs.indexed)
        i == index ? SubScore(s.name, winner) : s,
    ];
  });
}

class _WinnerChip extends StatelessWidget {
  const _WinnerChip({
    required this.name,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      style: OutlinedButton.styleFrom(
        backgroundColor: selected ? color : null,
        foregroundColor: selected ? onColorFor(color) : color,
        side: BorderSide(color: color, width: 2),
      ),
      onPressed: onTap,
      child: Text(name, overflow: TextOverflow.ellipsis),
    );
  }
}

/// Podgląd punktów, zanim wynik zostanie zapisany.
class _Preview extends StatelessWidget {
  const _Preview({
    required this.tournament,
    required this.game,
    required this.check,
  });

  final Tournament tournament;
  final TournamentGame game;
  final ResultCheck check;

  @override
  Widget build(BuildContext context) {
    final winner = check.winner;
    final problem = check.problem;
    final warning = check.warning;
    if (problem != null || winner == null) {
      return Text(
        problem ?? 'Wpisz wynik.',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: check.isTie ? Colors.orangeAccent : AppColors.textMuted,
        ),
      );
    }
    final points = ScoringRules.points(
      winner: winner,
      weight: game.game.weight,
      favorite: game.favorite,
      jokerP1: game.jokerP1,
      jokerP2: game.jokerP2,
    );
    return Column(
      children: [
        Text(
          'Wygrywa ${tournament.nameOf(winner)}: '
          '+${points.p1 + points.p2} pkt',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: tournament.colorOf(winner),
          ),
        ),
        for (final bonus in points.bonuses)
          Text(
            ScoringRules.bonusLabel(bonus),
            style: const TextStyle(color: AppColors.textMuted),
          ),
        if (warning != null)
          Text(warning, style: const TextStyle(color: Colors.orangeAccent)),
      ],
    );
  }
}
