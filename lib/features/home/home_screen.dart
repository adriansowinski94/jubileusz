import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/config.dart';
import '../../data/supabase_providers.dart';
import '../../data/tournament_repository.dart';
import '../../services/media_files.dart';
import '../../state/auth_providers.dart';
import '../../state/tournament_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/media_folder.dart';
import '../../widgets/phones_dialog.dart';
import '../../widgets/rules_dialog.dart';
import '../../widgets/score_board.dart';

/// Strona startowa.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tournament = ref.watch(tournamentProvider);
    final isHost = ref.watch(isHostProvider);
    final accent = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      'CENTRUM DOWODZENIA',
                      style: TextStyle(
                        fontSize: 44,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                        color: accent,
                        shadows: [Shadow(color: accent, blurRadius: 32)],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  AsyncView(
                    value: tournament,
                    onRetry: () => ref.invalidate(tournamentProvider),
                    builder: (state) => _HomeBody(state: state, isHost: isHost),
                  ),
                  const SizedBox(height: 16),
                  const MediaFolderCard(),
                  const SizedBox(height: 8),
                  const _Footer(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.state, required this.isHost});

  final TournamentState? state;
  final bool isHost;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = state;
    final active = current != null && !current.tournament.finished;
    return Column(
      children: [
        if (current != null) ...[
          Text(
            current.tournament.finished
                ? '${current.tournament.name} – zakończony'
                : current.tournament.name,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 18),
          ),
          ScoreBoard(state: current),
        ],
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            if (active)
              _HomeButton(
                icon: Icons.play_arrow,
                label: isHost ? 'GRAJ DALEJ' : 'OGLĄDAJ TURNIEJ',
                primary: true,
                onPressed: () => context.go('/turniej'),
              ),
            if (current != null)
              _HomeButton(
                icon: Icons.leaderboard,
                label: 'WYNIKI',
                onPressed: () => context.go('/wyniki'),
              ),
            if (isHost && !active)
              _HomeButton(
                icon: Icons.add,
                label: 'NOWY TURNIEJ',
                primary: true,
                onPressed: () => context.go('/nowy'),
              ),
            if (!mediaSupported)
              _HomeButton(
                icon: Icons.settings_remote,
                label: 'PILOT',
                onPressed: () => context.go('/pilot'),
              ),
            if (isHost)
              _HomeButton(
                icon: Icons.smartphone,
                label: 'TELEFONY',
                onPressed: () => showPhonesDialog(context, ref),
              ),
            _HomeButton(
              icon: Icons.menu_book,
              label: 'ZASADY PUNKTACJI',
              onPressed: () => showRulesDialog(context),
            ),
            _HomeButton(
              icon: Icons.sports_esports,
              label: 'PULA GIER',
              onPressed: () => context.go('/pula'),
            ),
            _HomeButton(
              icon: Icons.history,
              label: 'HISTORIA',
              onPressed: () => context.go('/historia'),
            ),
            _HomeButton(
              icon: Icons.style,
              label: 'KARTY',
              onPressed: () => context.go('/karty'),
            ),
            _HomeButton(
              icon: Icons.settings,
              label: 'USTAWIENIA',
              onPressed: () => context.go('/ustawienia'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HomeButton extends StatelessWidget {
  const _HomeButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 24, vertical: 20);
    return primary
        ? FilledButton.icon(
            style: FilledButton.styleFrom(padding: padding),
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          )
        : OutlinedButton.icon(
            style: OutlinedButton.styleFrom(padding: padding),
            onPressed: onPressed,
            icon: Icon(icon),
            label: Text(label),
          );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authUserProvider).value;
    final isHost = ref.watch(isHostProvider);
    return Column(
      children: [
        if (user == null)
          TextButton.icon(
            onPressed: () => context.go('/logowanie'),
            icon: const Icon(Icons.login),
            label: const Text('ZALOGUJ, ABY STEROWAĆ'),
          )
        else
          TextButton.icon(
            onPressed: () =>
                guard(context, () => ref.read(supabaseProvider).auth.signOut()),
            icon: const Icon(Icons.logout),
            label: Text('WYLOGUJ (${user.email ?? 'konto turnieju'})'),
          ),
        if (user != null && !isHost)
          const Text(
            'To konto nie ma roli turnieju – uruchom skrypt 003 w Supabase, '
            'potem wyloguj się i zaloguj ponownie.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.orangeAccent),
          ),
        const Text(
          'v${AppConfig.version}',
          style: TextStyle(color: AppColors.textMuted),
        ),
      ],
    );
  }
}
