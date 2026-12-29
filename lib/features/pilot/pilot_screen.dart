import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/player_palette.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../domain/pilot_protocol.dart';
import '../../state/pilot_client.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/score_board.dart';
import 'pilot_cards.dart';
import 'pilot_sounds.dart';

/// Pilot na telefonie. [code] pochodzi z kodu QR (adres `?kod=`).
class PilotScreen extends ConsumerStatefulWidget {
  const PilotScreen({super.key, this.code});

  final String? code;

  @override
  ConsumerState<PilotScreen> createState() => _PilotScreenState();
}

class _PilotScreenState extends ConsumerState<PilotScreen> {
  late final AppLifecycleListener _lifecycle;
  late String? _code =
      PilotCode.clean(widget.code) ?? ref.read(pilotClientProvider).code;

  @override
  void initState() {
    super.initState();
    // Po odblokowaniu telefonu od razu odświeżamy widok.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(pilotClientProvider.notifier).hello(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
  }

  /// Wraca do gracza wybranego wcześniej na tym telefonie.
  void _resume() {
    if (!mounted) return;
    final code = _code;
    final link = ref.read(pilotClientProvider);
    if (code == null || (link.player != null && link.code == code)) return;
    final client = ref.read(pilotClientProvider.notifier);
    final player = client.lastPlayer(code);
    if (player != null) client.connect(code, player);
  }

  @override
  void didUpdateWidget(PilotScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Zeskanowano nowy kod przy otwartym pilocie.
    final code = PilotCode.clean(widget.code);
    if (code != null && widget.code != oldWidget.code) _code = code;
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pilotClientProvider, (before, after) {
      final message = after.message;
      if (message != null && before?.messageNumber != after.messageNumber) {
        showMessage(context, message);
      }
    });
    final link = ref.watch(pilotClientProvider);
    final code = _code;
    final Widget body;
    if (code == null) {
      body = _CodeForm(onCode: (value) => setState(() => _code = value));
    } else if (link.player == null || link.code != code) {
      body = _PlayerChoice(
        code: code,
        onChangeCode: () => setState(() => _code = null),
      );
    } else {
      body = _Remote(link: link);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pilot'),
        leading: IconButton(
          icon: const Icon(Icons.home),
          tooltip: 'Strona startowa',
          onPressed: () => context.go('/'),
        ),
        actions: [
          if (link.player != null)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Zmień gracza',
              onPressed: () =>
                  ref.read(pilotClientProvider.notifier).disconnect(),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: body,
          ),
        ),
      ),
    );
  }
}

class _CodeForm extends StatefulWidget {
  const _CodeForm({required this.onCode});

  final ValueChanged<String> onCode;

  @override
  State<_CodeForm> createState() => _CodeFormState();
}

class _CodeFormState extends State<_CodeForm> {
  final _field = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final code = PilotCode.clean(_field.text);
    if (code == null) {
      setState(() => _error = 'Kod ma ${PilotCode.length} znaków.');
    } else {
      widget.onCode(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(24),
      children: [
        const Icon(Icons.qr_code_scanner, size: 64, color: AppColors.gold),
        const SizedBox(height: 16),
        const Text(
          'Zeskanuj kod QR z głównego ekranu (ikona telefonu na górnym '
          'pasku) albo wpisz kod spod niego.',
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _field,
          textAlign: TextAlign.center,
          textCapitalization: TextCapitalization.characters,
          autocorrect: false,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w900,
            letterSpacing: 6,
          ),
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            errorText: _error,
          ),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: 16),
        FilledButton(onPressed: _submit, child: const Text('DALEJ')),
      ],
    );
  }
}

class _PlayerChoice extends ConsumerWidget {
  const _PlayerChoice({required this.code, required this.onChangeCode});

  final String code;
  final VoidCallback onChangeCode;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournament = ref.watch(tournamentProvider).value?.tournament;
    final players = ref.watch(playersProvider).value ?? const <Player>[];
    String name(int player) =>
        tournament?.nameOf(player) ??
        (players.length >= 2 ? players[player - 1].name : 'Gracz $player');
    Color color(int player) =>
        tournament?.colorOf(player) ??
        (players.length >= 2
            ? colorFromHex(players[player - 1].colorHex)
            : AppColors.gold);
    return ListView(
      shrinkWrap: true,
      padding: const EdgeInsets.all(24),
      children: [
        const Text(
          'KIM JESTEŚ?',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 24),
        for (final player in [1, 2])
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.all(28),
                backgroundColor: color(player),
                foregroundColor: onColorFor(color(player)),
              ),
              onPressed: () =>
                  ref.read(pilotClientProvider.notifier).connect(code, player),
              child: Text(
                name(player).toUpperCase(),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        const Text(
          'Miejsce zostaje przypisane do tego telefonu, '
          'więc rywal nie podejrzy Twoich kart.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 8),
        TextButton(onPressed: onChangeCode, child: Text('Kod: $code (zmień)')),
      ],
    );
  }
}

/// Właściwy pilot po połączeniu.
class _Remote extends ConsumerWidget {
  const _Remote({required this.link});

  final PilotLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(tournamentProvider).value;
    final view = link.view;
    final player = link.player ?? 1;
    final gameId = view?.gameId;
    final game = gameId == null ? null : state?.gameById(gameId);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (link.status != PilotStatus.connected) _Status(link: link),
        if (view != null) ...[
          if (state != null && game != null)
            PilotReaction(state: state, game: game, player: player, view: view),
          if (state != null) ScoreBoard(state: state),
          if (state != null && game != null) ...[
            _GameInfo(state: state, game: game, player: player),
            PilotCards(state: state, game: game, player: player, view: view),
          ] else
            const SectionCard(
              child: Text(
                'Nie ma teraz gry do rozegrania.',
                textAlign: TextAlign.center,
              ),
            ),
          PilotSounds(files: view.sounds),
        ],
      ],
    );
  }
}

class _Status extends ConsumerWidget {
  const _Status({required this.link});

  final PilotLink link;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lost = link.status == PilotStatus.lost;
    return SectionCard(
      borderColor: lost ? Colors.orangeAccent : null,
      child: Column(
        children: [
          if (!lost) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            lost
                ? 'Główny ekran nie odpowiada. Sprawdź, czy apka na nim działa '
                      'i jest zalogowana. Jeśli kod się zmienił, zeskanuj go '
                      'jeszcze raz.'
                : 'Łączę z głównym ekranem…',
            textAlign: TextAlign.center,
          ),
          if (lost)
            TextButton(
              onPressed: () => ref.read(pilotClientProvider.notifier).hello(),
              child: const Text('SPRÓBUJ PONOWNIE'),
            ),
        ],
      ),
    );
  }
}

/// Bieżąca gra, zasady i Joker.
class _GameInfo extends ConsumerWidget {
  const _GameInfo({
    required this.state,
    required this.game,
    required this.player,
  });

  final TournamentState state;
  final TournamentGame game;
  final int player;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = state.tournament.colorOf(player);
    final joker = game.jokerOf(player);
    final left = state.jokersLeft(player);
    final drawn = game.draw.valueFor(player);
    return SectionCard(
      title: 'GRA ${game.orderNo}: ${game.game.shortName.toUpperCase()}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (game.game.rules.isNotEmpty) Text(game.game.rules),
          if (drawn != null) ...[
            const SizedBox(height: 8),
            Text(
              'Grasz: $drawn',
              style: TextStyle(fontWeight: FontWeight.w800, color: color),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.all(20),
              backgroundColor: joker ? AppColors.gold : color,
              foregroundColor: joker ? Colors.black : onColorFor(color),
            ),
            onPressed: joker || left > 0
                ? () => ref
                      .read(pilotClientProvider.notifier)
                      .send(PilotAction.joker, value: !joker)
                : null,
            icon: Icon(joker ? Icons.star : Icons.star_outline),
            label: Text(
              joker
                  ? 'JOKER ZGŁOSZONY (cofnij)'
                  : left > 0
                  ? 'ZAGRAJ JOKERA (masz $left)'
                  : 'BRAK JOKERÓW',
            ),
          ),
        ],
      ),
    );
  }
}
