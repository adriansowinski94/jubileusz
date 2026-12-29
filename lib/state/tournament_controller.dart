import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_providers.dart';
import '../data/tournament_repository.dart';

/// Bieżący turniej na żywo: zmiana na jednym urządzeniu odświeża pozostałe.
class TournamentController extends AsyncNotifier<TournamentState?> {
  Timer? _debounce;

  @override
  Future<TournamentState?> build() {
    final client = ref.watch(supabaseProvider);
    final repository = ref.watch(tournamentRepositoryProvider);

    void onChange(PostgresChangePayload _) {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 300), refresh);
    }

    final channel = client
        .channel('tournament-live')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tournaments',
          callback: onChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'tournament_games',
          callback: onChange,
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'card_plays',
          callback: onChange,
        )
        .subscribe();
    ref.onDispose(() {
      _debounce?.cancel();
      unawaited(client.removeChannel(channel));
    });

    return repository.fetchCurrent();
  }

  /// Pobiera stan od nowa. Przy braku sieci zostaje ostatni znany.
  Future<void> refresh() async {
    try {
      final next = await ref.read(tournamentRepositoryProvider).fetchCurrent();
      if (ref.mounted) state = AsyncData(next);
    } catch (error, stack) {
      if (ref.mounted && !state.hasValue) state = AsyncError(error, stack);
    }
  }

  /// Wykonuje zapis i od razu odświeża ekran.
  Future<T> run<T>(
    Future<T> Function(TournamentRepository repository) action,
  ) async {
    final result = await action(ref.read(tournamentRepositoryProvider));
    await refresh();
    return result;
  }
}

final tournamentProvider =
    AsyncNotifierProvider<TournamentController, TournamentState?>(
      TournamentController.new,
    );
