import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/cards/cards_print_screen.dart';
import '../features/cards/cards_screen.dart';
import '../features/champion/champion_screen.dart';
import '../features/game/game_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/login/login_screen.dart';
import '../features/pilot/pilot_screen.dart';
import '../features/pool/pool_screen.dart';
import '../features/results/results_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/tournament/tournament_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      _route('/', (_) => const HomeScreen()),
      _route('/logowanie', (_) => const LoginScreen()),
      _route('/nowy', (_) => const SetupScreen()),
      _route('/turniej', (_) => const TournamentScreen()),
      _route(
        '/gra/:id',
        (state) => GameScreen(gameId: state.pathParameters['id'] ?? ''),
      ),
      _route('/wyniki', (_) => const ResultsScreen()),
      _route('/mistrz', (_) => const ChampionScreen()),
      _route('/historia', (_) => const HistoryScreen()),
      _route(
        '/historia/:id',
        (state) => HistoryDetailScreen(id: state.pathParameters['id'] ?? ''),
      ),
      _route('/pula', (_) => const PoolScreen()),
      _route('/ustawienia', (_) => const SettingsScreen()),
      _route('/karty', (_) => const CardsScreen()),
      _route('/karty/druk', (_) => const CardsPrintScreen()),
      _route(
        '/pilot',
        (state) => PilotScreen(code: state.uri.queryParameters['kod']),
      ),
    ],
    errorBuilder: (context, state) => const HomeScreen(),
  );
});

/// Ekran z płynnym przejściem: pojawia się i lekko dosuwa od dołu.
GoRoute _route(String path, Widget Function(GoRouterState state) screen) =>
    GoRoute(
      path: path,
      pageBuilder: (context, state) => CustomTransitionPage<void>(
        key: state.pageKey,
        child: screen(state),
        transitionsBuilder: (context, animation, _, child) {
          final curved = animation.drive(
            CurveTween(curve: Curves.easeOutCubic),
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: curved.drive(
                Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero),
              ),
              child: child,
            ),
          );
        },
      ),
    );
