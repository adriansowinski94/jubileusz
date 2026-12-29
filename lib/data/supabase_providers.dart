import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/cards.dart';
import 'card_repository.dart';
import 'catalog_repository.dart';
import 'models.dart';
import 'tournament_repository.dart';

final supabaseProvider = Provider<SupabaseClient>(
  (ref) => Supabase.instance.client,
);

final catalogRepositoryProvider = Provider<CatalogRepository>(
  (ref) => CatalogRepository(ref.watch(supabaseProvider)),
);

final tournamentRepositoryProvider = Provider<TournamentRepository>(
  (ref) => TournamentRepository(ref.watch(supabaseProvider)),
);

final cardRepositoryProvider = Provider<CardRepository>(
  (ref) => CardRepository(ref.watch(supabaseProvider)),
);

final cardsProvider = FutureProvider<List<SpecialCard>>(
  (ref) => ref.watch(cardRepositoryProvider).fetchCards(),
);

final gamesProvider = FutureProvider<List<Game>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchGames(),
);

final categoriesProvider = FutureProvider<List<GameCategory>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchCategories(),
);

final playersProvider = FutureProvider<List<Player>>(
  (ref) => ref.watch(catalogRepositoryProvider).fetchPlayers(),
);

/// Zakończone turnieje; wczytywane od nowa przy każdym wejściu w historię.
final historyProvider = FutureProvider.autoDispose<List<TournamentState>>(
  (ref) => ref.watch(tournamentRepositoryProvider).fetchHistory(),
);
