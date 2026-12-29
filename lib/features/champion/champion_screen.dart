import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/errors.dart';
import '../../data/tournament_repository.dart';
import '../../domain/media_names.dart';
import '../../domain/pot.dart';
import '../../services/diploma_pdf.dart';
import '../../services/save_file.dart';
import '../../state/sound_player.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/award_chip.dart';
import '../../widgets/common.dart';
import '../../widgets/show/confetti.dart';
import 'diploma.dart';

/// Wielki finał: mistrz, konfetti, fanfary i dyplom.
class ChampionScreen extends ConsumerWidget {
  const ChampionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(tournamentProvider);
    return AppPage(
      title: 'Mistrz',
      backTo: '/turniej',
      child: AsyncView(
        value: value,
        onRetry: () => ref.invalidate(tournamentProvider),
        builder: (state) => state == null || !state.tournament.finished
            ? const Center(child: Text('Turniej jeszcze trwa.'))
            : _Champion(state: state),
      ),
    );
  }
}

class _Champion extends ConsumerStatefulWidget {
  const _Champion({required this.state});

  final TournamentState state;

  @override
  ConsumerState<_Champion> createState() => _ChampionState();
}

class _ChampionState extends ConsumerState<_Champion> {
  final _diploma = GlobalKey();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(soundPlayerProvider).effect(Sfx.champion));
  }

  Future<void> _save() async {
    final boundary = _diploma.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) return;
    setState(() => _saving = true);
    var saved = false;
    final ok = await guard(context, () async {
      final image = await boundary.toImage(pixelRatio: 2);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (png == null) {
        throw const AppException('Nie udało się przygotować dyplomu.');
      }
      final year = DateTime.now().year;
      try {
        saved = await saveDiplomaPdf(
          png.buffer.asUint8List(),
          'dyplom_$year.pdf',
        );
      } catch (_) {
        throw const AppException(
          'Nie udało się zapisać pliku. Spróbuj w innym folderze.',
        );
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok && saved) showMessage(context, 'Dyplom zapisany.');
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final t = state.tournament;
    return Stack(
      children: [
        // Nie ListView: dyplom musi być narysowany także poza ekranem.
        SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              const Icon(Icons.emoji_events, size: 120, color: AppColors.gold),
              const Text(
                'MISTRZEM ZOSTAJE',
                textAlign: TextAlign.center,
                style: TextStyle(letterSpacing: 6, color: AppColors.textMuted),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 1500),
                curve: Curves.elasticOut,
                builder: (context, value, child) =>
                    Transform.scale(scale: value, child: child),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    t.nameOf(t.winnerSide).toUpperCase(),
                    style: const TextStyle(
                      fontSize: 96,
                      fontWeight: FontWeight.w900,
                      color: AppColors.gold,
                      shadows: [Shadow(color: AppColors.gold, blurRadius: 48)],
                    ),
                  ),
                ),
              ),
              Text(
                '${state.standings.p1} : ${state.standings.p2}   •   '
                'wygrana ${PotRules.format(state.pot)}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 24),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (canSaveFiles)
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: const Icon(Icons.picture_as_pdf),
                      label: Text(
                        _saving ? 'ZAPISUJĘ…' : 'ZAPISZ DYPLOM (PDF)',
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => context.go('/wyniki'),
                    icon: const Icon(Icons.leaderboard),
                    label: const Text('WYNIKI'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 720),
                  child: FittedBox(
                    child: RepaintBoundary(
                      key: _diploma,
                      child: Diploma(state: state),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AwardsCard(tournament: t, awards: state.awards),
              const SizedBox(height: 24),
            ],
          ),
        ),
        Positioned.fill(child: Confetti(colors: [t.colorOf(t.winnerSide)])),
      ],
    );
  }
}
