import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/game_picker.dart';

/// Błąd z gotowym komunikatem dla użytkownika.
class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Czytelny komunikat zamiast surowego wyjątku.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is StateError) return error.message;
  if (error is PickException) return error.message;
  if (error is AuthException) {
    return error.code == 'invalid_credentials'
        ? 'Zły e-mail albo hasło.'
        : 'Logowanie: ${error.message}';
  }
  if (error is PostgrestException) {
    return switch (error.code) {
      '42501' => 'Brak uprawnień – zaloguj się kontem turnieju.',
      '23503' => 'Nie można usunąć – ten wpis jest używany.',
      '23505' => 'Taki wpis już istnieje.',
      _ => 'Baza: ${error.message}',
    };
  }
  return 'Brak połączenia z bazą. Sprawdź internet i spróbuj ponownie.';
}
