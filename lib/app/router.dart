import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/game/game_screen.dart';
import '../features/home/home_screen.dart';
import '../features/login/login_screen.dart';
import '../features/pilot/pilot_screen.dart';
import '../features/pool/pool_screen.dart';
import '../features/results/results_screen.dart';
import '../features/setup/setup_screen.dart';
import '../features/tournament/tournament_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
      GoRoute(
        path: '/logowanie',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(path: '/nowy', builder: (context, state) => const SetupScreen()),
      GoRoute(
        path: '/turniej',
        builder: (context, state) => const TournamentScreen(),
      ),
      GoRoute(
        path: '/gra/:id',
        builder: (context, state) =>
            GameScreen(gameId: state.pathParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/wyniki',
        builder: (context, state) => const ResultsScreen(),
      ),
      GoRoute(path: '/pula', builder: (context, state) => const PoolScreen()),
      GoRoute(path: '/pilot', builder: (context, state) => const PilotScreen()),
    ],
    errorBuilder: (context, state) => const HomeScreen(),
  );
});
