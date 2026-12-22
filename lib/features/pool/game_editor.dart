import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../domain/draws.dart';
import '../../domain/favorite.dart';
import '../../domain/result_rules.dart';
import '../../widgets/common.dart';
import '../../widgets/favorite_picker.dart';
import '../../widgets/number_stepper.dart';

/// Dodawanie i edycja gry (id = 0: nowa).
class GameEditor extends ConsumerStatefulWidget {
  const GameEditor({
    super.key,
    required this.game,
    required this.categories,
    required this.name1,
    required this.name2,
    required this.color1,
    required this.color2,
  });

  final Game game;
  final List<GameCategory> categories;
  final String name1;
  final String name2;
  final Color color1;
  final Color color2;

  @override
  ConsumerState<GameEditor> createState() => _GameEditorState();
}

class _GameEditorState extends ConsumerState<GameEditor> {
  late final _name = TextEditingController(text: widget.game.name);
  late final _rules = TextEditingController(text: widget.game.rules);
  late final _components = TextEditingController(
    text: widget.game.components.join('\n'),
  );
  late final _drawLabel = TextEditingController(
    text: widget.game.drawLabel ?? '',
  );
  late final _drawPool = TextEditingController(
    text: widget.game.drawPool.join('\n'),
  );
  late int _categoryId = widget.game.categoryId;
  late bool _isGroup = widget.game.isGroup;
  late int _weight = widget.game.weight;
  late ScoreType _scoreType = widget.game.id == 0
      ? ScoreType.wins
      : widget.game.scoreType;
  late int _target = widget.game.scoreTarget ?? 5;
  late Favorite _favorite = widget.game.favorite;
  late DrawType? _drawType = widget.game.drawType;
  late bool _active = widget.game.active;
  bool _busy = false;
  String? _error;

  bool get _isNew => widget.game.id == 0;

  @override
  void dispose() {
    for (final c in [_name, _rules, _components, _drawLabel, _drawPool]) {
      c.dispose();
    }
    super.dispose();
  }

  static List<String> _lines(TextEditingController controller) => [
    for (final line in controller.text.split('\n'))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await guard(
      context,
      action,
      onError: (message) => setState(() => _error = message),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    ref.invalidate(gamesProvider);
    Navigator.of(context).pop();
  }

  String? _problem() {
    if (_name.text.trim().isEmpty) return 'Wpisz nazwę gry.';
    if (_isGroup && _lines(_components).length < 2) {
      return 'Grupa potrzebuje co najmniej 2 gier (każda w osobnej linii).';
    }
    if (_drawType != null && _lines(_drawPool).length < 2) {
      return 'Losowanie potrzebuje co najmniej 2 pozycji w puli.';
    }
    return null;
  }

  Future<void> _save() async {
    final problem = _problem();
    if (problem != null) {
      setState(() => _error = problem);
      return;
    }
    final label = _drawLabel.text.trim();
    final game = Game(
      id: widget.game.id,
      name: _name.text.trim(),
      categoryId: _categoryId,
      rules: _rules.text.trim(),
      isGroup: _isGroup,
      components: _isGroup ? _lines(_components) : const [],
      weight: _weight,
      scoreType: _isGroup ? ScoreType.aggregate : _scoreType,
      scoreTarget: !_isGroup && _scoreType == ScoreType.wins ? _target : null,
      favorite: _favorite,
      drawType: _drawType,
      drawLabel: label.isEmpty ? null : label,
      drawPool: _drawType == null ? const [] : _lines(_drawPool),
      active: _active,
    );
    await _run(() => ref.read(catalogRepositoryProvider).saveGame(game));
  }

  Future<void> _delete() async {
    final ok = await confirm(
      context,
      title: 'Usunąć grę?',
      message:
          'Gry użytej w turnieju nie da się usunąć – wtedy ją wyłącz z puli.',
      action: 'USUŃ',
    );
    if (!ok || !mounted) return;
    await _run(
      () => ref.read(catalogRepositoryProvider).deleteGame(widget.game.id),
    );
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _isNew ? 'NOWA GRA' : 'GRA NR ${widget.game.id}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: _fields(),
              ),
            ),
            if (error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  error,
                  style: const TextStyle(color: Colors.redAccent),
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  if (!_isNew)
                    TextButton(
                      onPressed: _busy ? null : _delete,
                      child: const Text('USUŃ'),
                    ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('ANULUJ'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _busy ? null : _save,
                    child: Text(_busy ? 'ZAPISUJĘ…' : 'ZAPISZ'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _fields() => [
    _field(_name, 'Nazwa'),
    _field(_rules, 'Zasady', lines: 3),
    _chips('Kategoria', [
      for (final c in widget.categories)
        ChoiceChip(
          label: Text(c.name),
          selected: _categoryId == c.id,
          onSelected: (_) => setState(() => _categoryId = c.id),
        ),
    ]),
    _chips('Punkty za wygraną', [
      for (final w in [1, 2, 3])
        ChoiceChip(
          label: Text('$w pkt'),
          selected: _weight == w,
          onSelected: (_) => setState(() => _weight = w),
        ),
    ]),
    _labelled(
      'Faworyt',
      FavoritePicker(
        value: _favorite,
        name1: widget.name1,
        name2: widget.name2,
        color1: widget.color1,
        color2: widget.color2,
        onChanged: (f) => setState(() => _favorite = f),
      ),
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('Grupa kilku gier'),
      subtitle: const Text('Wygrywa ten, kto wygra więcej gier z listy'),
      value: _isGroup,
      onChanged: (v) => setState(() => _isGroup = v),
    ),
    if (_isGroup)
      _field(_components, 'Gry w grupie (każda w osobnej linii)', lines: 4)
    else ...[
      _chips('Jak wpisujemy wynik', [
        for (final t in ScoreType.values)
          ChoiceChip(
            label: Text(t == ScoreType.aggregate ? 'Suma dyscyplin' : t.label),
            selected: _scoreType == t,
            onSelected: (_) => setState(() => _scoreType = t),
          ),
      ]),
      if (_scoreType == ScoreType.wins)
        _labelled(
          'Do ilu wygranych',
          NumberStepper(
            value: _target,
            min: 1,
            max: 99,
            onChanged: (v) => setState(() => _target = v),
          ),
        ),
    ],
    _chips('Losowanie przed grą', [
      ChoiceChip(
        label: const Text('Brak'),
        selected: _drawType == null,
        onSelected: (_) => setState(() => _drawType = null),
      ),
      for (final d in DrawType.values)
        ChoiceChip(
          label: Text(d.label),
          selected: _drawType == d,
          onSelected: (_) => setState(() => _drawType = d),
        ),
    ]),
    if (_drawType != null) ...[
      _field(_drawLabel, 'Tytuł losowania, np. MECZ KLUBOWY'),
      _field(_drawPool, 'Pula losowania (każda w osobnej linii)', lines: 5),
    ],
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('W puli'),
      subtitle: const Text('Wyłączona gra nie pojawia się w kreatorze'),
      value: _active,
      onChanged: (v) => setState(() => _active = v),
    ),
  ];

  Widget _field(
    TextEditingController controller,
    String label, {
    int lines = 1,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextField(
      controller: controller,
      minLines: lines,
      maxLines: lines == 1 ? 1 : 12,
      decoration: InputDecoration(
        labelText: label,
        alignLabelWithHint: true,
        border: const OutlineInputBorder(),
      ),
    ),
  );

  Widget _labelled(String label, Widget child) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        child,
      ],
    ),
  );

  Widget _chips(String label, List<Widget> chips) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: chips),
      ],
    ),
  );
}
