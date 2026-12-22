import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/supabase_providers.dart';

/// Zalogowany użytkownik (null = gość, tylko podgląd).
final authUserProvider = StreamProvider<User?>((ref) async* {
  final auth = ref.watch(supabaseProvider).auth;
  yield auth.currentUser;
  // Chwilowy brak internetu przy odświeżaniu sesji nie wylogowuje z apki.
  yield* auth.onAuthStateChange
      .handleError((Object _) {})
      .map((state) => state.session?.user);
});

/// Czy to konto turnieju (rola `host` nadana skryptem 003). Prawdziwa
/// blokada zapisu jest w bazie (RLS), tu tylko ukrywamy przyciski.
final isHostProvider = Provider<bool>((ref) {
  final user = ref.watch(authUserProvider).value;
  return user?.appMetadata['role'] == 'host';
});
