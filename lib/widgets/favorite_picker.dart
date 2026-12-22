import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../domain/favorite.dart';

/// Wybór faworyta gry z 5 poziomów.
class FavoritePicker extends StatelessWidget {
  const FavoritePicker({
    super.key,
    required this.value,
    required this.name1,
    required this.name2,
    required this.color1,
    required this.color2,
    required this.onChanged,
  });

  final Favorite value;
  final String name1;
  final String name2;
  final Color color1;
  final Color color2;
  final ValueChanged<Favorite> onChanged;

  Color _color(Favorite f) => switch (f.side) {
    1 => color1,
    2 => color2,
    _ => AppColors.textMuted,
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<Favorite>(
      tooltip: 'Zmień faworyta',
      initialValue: value,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final f in Favorite.values)
          PopupMenuItem(
            value: f,
            child: Text(
              f.label(name1, name2),
              style: TextStyle(color: _color(f)),
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value.label(name1, name2),
              style: TextStyle(
                color: _color(value),
                fontWeight: FontWeight.w700,
              ),
            ),
            const Icon(Icons.arrow_drop_down, size: 18),
          ],
        ),
      ),
    );
  }
}
