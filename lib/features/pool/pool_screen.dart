import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/category_icons.dart';
import '../../core/player_palette.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../state/auth_providers.dart';
import '../../widgets/common.dart';
import 'category_dialog.dart';
import 'game_editor.dart';

/// Pula gier i kategorii.
class PoolScreen extends ConsumerWidget {
  const PoolScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(gamesProvider);
    final categories = ref.watch(categoriesProvider);
    final players = ref.watch(playersProvider);
    final isHost = ref.watch(isHostProvider);

    return AppPage(
      title: 'Pula gier',
      maxWidth: 900,
      child: AsyncView(
        value: games,
        onRetry: () => ref.invalidate(gamesProvider),
        builder: (pool) => AsyncView(
          value: categories,
          onRetry: () => ref.invalidate(categoriesProvider),
          builder: (cats) => _PoolList(
            games: pool,
            categories: cats,
            players: players.value ?? const [],
            isHost: isHost,
          ),
        ),
      ),
    );
  }
}

class _PoolList extends StatelessWidget {
  const _PoolList({
    required this.games,
    required this.categories,
    required this.players,
    required this.isHost,
  });

  final List<Game> games;
  final List<GameCategory> categories;
  final List<Player> players;
  final bool isHost;

  String _name(int player) =>
      players.length >= 2 ? players[player - 1].name : 'Gracz $player';

  Color _color(int player) => players.length >= 2
      ? colorFromHex(players[player - 1].colorHex)
      : AppColors.textMuted;

  void _edit(BuildContext context, Game game) {
    if (!isHost) return;
    showDialog<void>(
      context: context,
      builder: (context) => GameEditor(
        game: game,
        categories: categories,
        name1: _name(1),
        name2: _name(2),
        color1: _color(1),
        color2: _color(2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = games.where((g) => g.active).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Gier w puli: $active'
          '${games.length > active ? ' (wyłączone: ${games.length - active})' : ''}',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),
        if (isHost)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: categories.isEmpty
                    ? null
                    : () => _edit(
                        context,
                        Game(id: 0, name: '', categoryId: categories.first.id),
                      ),
                icon: const Icon(Icons.add),
                label: const Text('DODAJ GRĘ'),
              ),
              OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (context) => CategoryDialog(
                    category: GameCategory(
                      id: 0,
                      name: '',
                      sortOrder: categories.length + 1,
                    ),
                  ),
                ),
                icon: const Icon(Icons.create_new_folder),
                label: const Text('DODAJ KATEGORIĘ'),
              ),
            ],
          )
        else
          const ReadOnlyNotice(),
        for (final c in categories) _category(context, c),
      ],
    );
  }

  Widget _category(BuildContext context, GameCategory category) {
    final list = [
      for (final g in games)
        if (g.categoryId == category.id) g,
    ];
    return SectionCard(
      title: '${category.name.toUpperCase()} (${list.length})',
      trailing: isHost
          ? IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Edytuj kategorię',
              onPressed: () => showDialog<void>(
                context: context,
                builder: (context) => CategoryDialog(category: category),
              ),
            )
          : Icon(categoryIcon(category.icon)),
      child: Column(
        children: [
          if (list.isEmpty)
            const Text(
              'Brak gier.',
              style: TextStyle(color: AppColors.textMuted),
            ),
          for (final g in list)
            Material(
              type: MaterialType.transparency,
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: g.active,
                leading: CircleAvatar(
                  backgroundColor: AppColors.surface,
                  child: Text('${g.weight}'),
                ),
                title: Text(g.name),
                subtitle: Text(
                  g.active
                      ? g.favorite.label(_name(1), _name(2))
                      : 'Wyłączona z puli',
                  style: TextStyle(
                    color: g.favorite.side == 0
                        ? AppColors.textMuted
                        : _color(g.favorite.side),
                  ),
                ),
                trailing: isHost ? const Icon(Icons.chevron_right) : null,
                onTap: isHost ? () => _edit(context, g) : null,
              ),
            ),
        ],
      ),
    );
  }
}
