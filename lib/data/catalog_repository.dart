import 'package:supabase_flutter/supabase_flutter.dart';

import 'errors.dart';
import 'models.dart';

/// Pula gier, kategorie i gracze.
class CatalogRepository {
  const CatalogRepository(this._client);

  final SupabaseClient _client;

  Future<List<GameCategory>> fetchCategories() async {
    final rows = await _client
        .from('categories')
        .select()
        .order('sort_order', ascending: true);
    return [for (final row in rows) GameCategory.fromJson(row)];
  }

  Future<List<Game>> fetchGames() async {
    final rows = await _client
        .from('games')
        .select('*, category:categories(*)')
        .order('id', ascending: true);
    return [for (final row in rows) Game.fromJson(row)];
  }

  Future<List<Player>> fetchPlayers() async {
    final rows = await _client
        .from('players')
        .select()
        .order('name', ascending: true);
    return [for (final row in rows) Player.fromJson(row)];
  }

  /// Dodaje grę ([Game.id] = 0) albo zapisuje istniejącą.
  Future<void> saveGame(Game game) async {
    if (game.id == 0) {
      await _client.from('games').insert(game.toRow());
      return;
    }
    final rows = await _client
        .from('games')
        .update(game.toRow())
        .eq('id', game.id)
        .select('id');
    _requireChange(rows);
  }

  Future<void> deleteGame(int id) async {
    final rows = await _client.from('games').delete().eq('id', id).select('id');
    _requireChange(rows);
  }

  Future<void> saveCategory(GameCategory category) async {
    final row = {
      'name': category.name,
      'icon': category.icon,
      'sort_order': category.sortOrder,
    };
    if (category.id == 0) {
      await _client.from('categories').insert(row);
      return;
    }
    final rows = await _client
        .from('categories')
        .update(row)
        .eq('id', category.id)
        .select('id');
    _requireChange(rows);
  }

  Future<void> deleteCategory(int id) async {
    final rows = await _client
        .from('categories')
        .delete()
        .eq('id', id)
        .select('id');
    _requireChange(rows);
  }
}

/// Bez uprawnień baza nie zgłasza błędu, tylko nie zmienia żadnego wiersza.
void _requireChange(List<Json> rows) {
  if (rows.isEmpty) {
    throw const AppException(
      'Nic nie zapisano. Zaloguj się kontem turnieju i spróbuj ponownie.',
    );
  }
}
