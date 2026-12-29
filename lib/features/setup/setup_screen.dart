import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/category_icons.dart';
import '../../core/player_palette.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../domain/cards.dart';
import '../../domain/favorite.dart';
import '../../domain/game_picker.dart';
import '../../domain/pot.dart';
import '../../state/auth_providers.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/favorite_picker.dart';
import '../../widgets/number_stepper.dart';

/// Rok, od którego liczymy znajomość (2026 = 25 lat).
const _friendshipStart = 2001;

/// Kreator: gracze → gry → kolejność i pieniądze.
class SetupScreen extends ConsumerWidget {
  const SetupScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final categories = ref.watch(categoriesProvider);
    final players = ref.watch(playersProvider);
    final isHost = ref.watch(isHostProvider);
    final current = ref.watch(tournamentProvider).value;

    if (current != null && !current.tournament.finished) {
      return const AppPage(
        title: 'Nowy turniej',
        child: Center(
          child: Text(
            'Trwa już turniej. Dokończ go albo usuń w menu turnieju (⋮).',
          ),
        ),
      );
    }

    return AppPage(
      title: 'Nowy turniej',
      maxWidth: 900,
      child: !isHost
          ? const Padding(padding: EdgeInsets.all(16), child: ReadOnlyNotice())
          : AsyncView(
              value: games,
              onRetry: () => ref.invalidate(gamesProvider),
              builder: (pool) => AsyncView(
                value: categories,
                onRetry: () => ref.invalidate(categoriesProvider),
                builder: (cats) => AsyncView(
                  value: players,
                  onRetry: () => ref.invalidate(playersProvider),
                  builder: (people) => people.length < 2
                      ? const Center(child: Text('W bazie brakuje graczy.'))
                      : _SetupForm(
                          pool: [
                            for (final g in pool)
                              if (g.active) g,
                          ],
                          categories: cats,
                          player1: people[0],
                          player2: people[1],
                        ),
                ),
              ),
            ),
    );
  }
}

class _SetupForm extends ConsumerStatefulWidget {
  const _SetupForm({
    required this.pool,
    required this.categories,
    required this.player1,
    required this.player2,
  });

  final List<Game> pool;
  final List<GameCategory> categories;
  final Player player1;
  final Player player2;

  @override
  ConsumerState<_SetupForm> createState() => _SetupFormState();
}

class _SetupFormState extends ConsumerState<_SetupForm> {
  final _random = Random();
  final _scroll = ScrollController();
  late final TextEditingController _name;
  late final int _anniversary;
  late String _color1;
  late String _color2;
  late int _count;
  int _step = 0;
  bool _saving = false;

  /// Wybrane gry w kolejności grania.
  List<int> _picked = [];
  final Map<int, int> _quotas = {};
  final Map<int, Favorite> _favorites = {};
  bool _isTest = false;
  CardsMode _cardsMode = CardsMode.app;
  int _cardsPerPlayer = CardRules.defaultPerPlayer;
  double _entryFee = 5;
  double _rate = 0.2;

  @override
  void initState() {
    super.initState();
    // Turniej przygotowywany w grudniu jest już na kolejny rok.
    final now = DateTime.now();
    final year = now.month >= 10 ? now.year + 1 : now.year;
    _anniversary = year - _friendshipStart;
    _name = TextEditingController(text: '$_anniversary lat znajomości');
    _count = min(_anniversary, widget.pool.length);
    _color1 = _validColor(widget.player1.colorHex, null);
    _color2 = _validColor(widget.player2.colorHex, _color1);
  }

  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  static String _validColor(String hex, String? taken) {
    final match = PlayerPalette.byHex(hex);
    if (match != null && match.hex != taken) return match.hex;
    return PlayerPalette.all.firstWhere((c) => c.hex != taken).hex;
  }

  Game _game(int id) => widget.pool.firstWhere((g) => g.id == id);

  Favorite _favorite(int id) => _favorites[id] ?? _game(id).favorite;

  void _go(int step) {
    setState(() => _step = step);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _setCount(int value) {
    setState(() {
      _count = value;
      if (_picked.length > value) _picked = _picked.sublist(0, value);
    });
  }

  void _toggle(int id) {
    if (_picked.contains(id)) {
      setState(() => _picked = [..._picked]..remove(id));
    } else if (_picked.length < _count) {
      setState(() => _picked = [..._picked, id]);
    } else {
      showMessage(context, 'Masz już $_count gier. Najpierw odznacz inną.');
    }
  }

  void _draw({required bool keepPicked}) {
    try {
      final result = GamePicker.pick(
        pool: [for (final g in widget.pool) PickItem(g.id, g.categoryId)],
        count: _count,
        random: _random,
        quotas: _quotas,
        locked: keepPicked ? _picked.toSet() : const {},
        names: {for (final c in widget.categories) c.id: c.name},
      );
      setState(() => _picked = result);
    } on PickException catch (error) {
      showMessage(context, error.message);
    }
  }

  void _move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _picked.length) return;
    setState(() {
      final next = [..._picked];
      final id = next.removeAt(index);
      next.insert(target, id);
      _picked = next;
    });
  }

  Future<void> _start() async {
    // Po utworzeniu turnieju kreator znika, więc nawigację bierzemy wcześniej.
    final router = GoRouter.of(context);
    setState(() => _saving = true);
    final name = _name.text.trim();
    final data = NewTournament(
      name: name.isEmpty ? '$_anniversary lat znajomości' : name,
      year: _anniversary + _friendshipStart,
      anniversaryNo: _anniversary,
      player1Id: widget.player1.id,
      player2Id: widget.player2.id,
      color1Hex: _color1,
      color2Hex: _color2,
      entryFee: _entryFee,
      rate: _rate,
      games: [for (final id in _picked) SetupGame(id, _favorite(id))],
      quotas: Map.of(_quotas),
      isTest: _isTest,
      cardsMode: _cardsMode,
      cardsPerPlayer: _cardsPerPlayer,
    );
    final ok = await guard(
      context,
      () => ref.read(tournamentProvider.notifier).run((r) => r.create(data)),
    );
    if (mounted) setState(() => _saving = false);
    if (ok) router.go('/turniej');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _StepHeader(step: _step),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: switch (_step) {
              0 => _playersStep(),
              1 => _gamesStep(),
              _ => _summaryStep(),
            },
          ),
        ),
        _buildFooter(),
      ],
    );
  }

  Widget _buildFooter() {
    final complete = _picked.length == _count && _count > 0;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          if (_step > 0)
            OutlinedButton(
              onPressed: _saving ? null : () => _go(_step - 1),
              child: const Text('WSTECZ'),
            ),
          const Spacer(),
          if (_step < 2)
            FilledButton(
              onPressed: _step == 1 && !complete ? null : () => _go(_step + 1),
              child: Text(
                _step == 1 && !complete
                    ? 'WYBRANO ${_picked.length} Z $_count'
                    : 'DALEJ',
              ),
            )
          else
            FilledButton.icon(
              onPressed: _saving || !complete ? null : _start,
              icon: const Icon(Icons.flag),
              label: Text(_saving ? 'ZAPISUJĘ…' : 'START TURNIEJU'),
            ),
        ],
      ),
    );
  }

  List<Widget> _playersStep() => [
    SectionCard(
      title: 'NAZWA TURNIEJU',
      child: TextField(
        controller: _name,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      ),
    ),
    _ColorCard(
      name: widget.player1.name,
      selected: _color1,
      taken: _color2,
      onSelected: (hex) => setState(() => _color1 = hex),
    ),
    _ColorCard(
      name: widget.player2.name,
      selected: _color2,
      taken: _color1,
      onSelected: (hex) => setState(() => _color2 = hex),
    ),
  ];

  List<Widget> _gamesStep() => [
    SectionCard(
      title: 'LICZBA GIER',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NumberStepper(
            value: _count,
            min: 1,
            max: widget.pool.length,
            onChanged: _setCount,
          ),
          const SizedBox(height: 8),
          Text(
            widget.pool.length < _anniversary
                ? 'Na $_anniversary. rocznicę potrzeba $_anniversary gier, '
                      'a w puli jest ${widget.pool.length}. '
                      'Dodaj gry w „Pula gier”.'
                : 'W puli: ${widget.pool.length}.',
            style: const TextStyle(color: AppColors.textMuted),
          ),
        ],
      ),
    ),
    SectionCard(
      title: 'LOSOWANIE',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Możesz ustawić, ile gier ma być z danej kategorii. '
            '„Dowolnie” = decyduje los.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          const SizedBox(height: 8),
          for (final c in widget.categories) _quotaRow(c),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => _draw(keepPicked: false),
                icon: const Icon(Icons.casino),
                label: const Text('LOSUJ WSZYSTKIE'),
              ),
              if (_picked.isNotEmpty && _picked.length < _count)
                OutlinedButton.icon(
                  onPressed: () => _draw(keepPicked: true),
                  icon: const Icon(Icons.playlist_add),
                  label: const Text('DOLOSUJ BRAKUJĄCE'),
                ),
              if (_picked.isNotEmpty)
                TextButton(
                  onPressed: () => setState(() => _picked = []),
                  child: const Text('WYCZYŚĆ'),
                ),
            ],
          ),
        ],
      ),
    ),
    for (final c in widget.categories) _categoryCard(c),
  ];

  Widget _quotaRow(GameCategory category) {
    final available = widget.pool
        .where((g) => g.categoryId == category.id)
        .length;
    final quota = _quotas[category.id];
    return Row(
      children: [
        Icon(categoryIcon(category.icon), size: 20),
        const SizedBox(width: 8),
        Expanded(child: Text('${category.name} ($available)')),
        if (quota == null)
          TextButton(
            onPressed: available == 0
                ? null
                : () =>
                      setState(() => _quotas[category.id] = min(available, 3)),
            child: const Text('Dowolnie'),
          )
        else ...[
          NumberStepper(
            value: quota,
            min: 0,
            max: available,
            onChanged: (v) => setState(() => _quotas[category.id] = v),
          ),
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: 'Bez limitu',
            onPressed: () => setState(() => _quotas.remove(category.id)),
          ),
        ],
      ],
    );
  }

  Widget _categoryCard(GameCategory category) {
    final games = [
      for (final g in widget.pool)
        if (g.categoryId == category.id) g,
    ];
    if (games.isEmpty) return const SizedBox.shrink();
    final chosen = games.where((g) => _picked.contains(g.id)).length;
    return SectionCard(
      title: '${category.name.toUpperCase()}  $chosen/${games.length}',
      trailing: Icon(categoryIcon(category.icon)),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final g in games)
            FilterChip(
              label: Text(g.shortName),
              selected: _picked.contains(g.id),
              onSelected: (_) => _toggle(g.id),
            ),
        ],
      ),
    );
  }

  List<Widget> _summaryStep() {
    final forecast = PotRules.forecast(
      entryFee: _entryFee,
      rate: _rate,
      favorites: [for (final id in _picked) _favorite(id)],
    );
    return [
      SectionCard(
        title: 'PULA PIENIĘDZY',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Wpisowe od gracza: ${PotRules.format(_entryFee)}'),
            Slider(
              value: _entryFee,
              max: 50,
              divisions: 50,
              onChanged: (v) => setState(() => _entryFee = v.roundToDouble()),
            ),
            Text('Stawka za grę: ${PotRules.format(_rate)} × kurs zwycięzcy'),
            Slider(
              value: _rate,
              max: 2,
              divisions: 40,
              onChanged: (v) => setState(() => _rate = PotRules.round2(v)),
            ),
            Text(
              'Zwycięzca dostanie od ${PotRules.format(forecast.min)} '
              'do ${PotRules.format(forecast.max)}.',
              style: const TextStyle(
                color: AppColors.gold,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
      SectionCard(
        child: SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Próbny turniej'),
          subtitle: const Text(
            'Do sprawdzenia apki: można symulować wyniki, '
            'nie trafia do historii.',
          ),
          value: _isTest,
          onChanged: (v) => setState(() => _isTest = v),
        ),
      ),
      SectionCard(
        title: 'KARTY SPECJALNE',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final mode in CardsMode.values)
                  ChoiceChip(
                    label: Text(mode.label),
                    selected: _cardsMode == mode,
                    onSelected: (_) => setState(() => _cardsMode = mode),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(switch (_cardsMode) {
              CardsMode.off => 'Gracie bez kart.',
              CardsMode.app =>
                'Każdy zobaczy swoje karty tylko na swoim telefonie.',
              CardsMode.paper =>
                'Losujecie wydrukowane kartki (Karty → Kartki do druku). '
                    'W apce wybieracie kartę dopiero przy zagraniu.',
            }, style: const TextStyle(color: AppColors.textMuted)),
            if (_cardsMode == CardsMode.app)
              Row(
                children: [
                  const Expanded(child: Text('Kart na gracza')),
                  NumberStepper(
                    value: _cardsPerPlayer,
                    min: 1,
                    max: CardRules.maxPerPlayer,
                    onChanged: (v) => setState(() => _cardsPerPlayer = v),
                  ),
                ],
              ),
          ],
        ),
      ),
      SectionCard(
        title: 'KOLEJNOŚĆ I FAWORYCI',
        trailing: TextButton.icon(
          onPressed: () =>
              setState(() => _picked = [..._picked]..shuffle(_random)),
          icon: const Icon(Icons.shuffle),
          label: const Text('TASUJ'),
        ),
        child: Column(
          children: [
            for (final (index, id) in _picked.indexed) _orderRow(index, id),
          ],
        ),
      ),
    ];
  }

  Widget _orderRow(int index, int id) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(width: 32, child: Text('${index + 1}.')),
          Expanded(
            child: Text(_game(id).shortName, overflow: TextOverflow.ellipsis),
          ),
          FavoritePicker(
            value: _favorite(id),
            name1: widget.player1.name,
            name2: widget.player2.name,
            color1: colorFromHex(_color1),
            color2: colorFromHex(_color2),
            onChanged: (f) => setState(() => _favorites[id] = f),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_up),
            tooltip: 'Wyżej',
            onPressed: index == 0 ? null : () => _move(index, -1),
          ),
          IconButton(
            icon: const Icon(Icons.keyboard_arrow_down),
            tooltip: 'Niżej',
            onPressed: index == _picked.length - 1
                ? null
                : () => _move(index, 1),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.step});

  final int step;

  static const _titles = ['Gracze', 'Gry', 'Start'];

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          for (final (index, title) in _titles.indexed)
            Expanded(
              child: Column(
                children: [
                  Text(
                    '${index + 1}. $title',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: index == step ? accent : AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    height: 3,
                    color: index <= step ? accent : AppColors.surfaceHigh,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ColorCard extends StatelessWidget {
  const _ColorCard({
    required this.name,
    required this.selected,
    required this.taken,
    required this.onSelected,
  });

  final String name;
  final String selected;
  final String taken;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final color = colorFromHex(selected);
    return SectionCard(
      borderColor: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            name.toUpperCase(),
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final c in PlayerPalette.all)
                Tooltip(
                  message: c.hex == taken
                      ? '${c.label} – zajęty przez rywala'
                      : c.label,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: c.hex == taken ? null : () => onSelected(c.hex),
                    child: Opacity(
                      opacity: c.hex == taken ? 0.2 : 1,
                      child: CircleAvatar(
                        radius: 24,
                        backgroundColor: c.color,
                        child: c.hex == selected
                            ? Icon(Icons.check, color: c.onColor)
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
