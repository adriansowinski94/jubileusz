import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models.dart';
import '../domain/cards.dart';
import 'card_face.dart';

/// Potwierdzone zagranie; [value] to wybór (np. drużyna rywala) albo null.
class CardChoice {
  const CardChoice(this.value);

  final String? value;
}

/// Wiersz z kartą. [problem] = dlaczego nie można jej teraz zagrać.
class CardTile extends StatelessWidget {
  const CardTile({
    super.key,
    required this.card,
    required this.problem,
    required this.onTap,
  });

  final SpecialCard card;
  final String? problem;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reason = problem;
    return Material(
      type: MaterialType.transparency,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        enabled: reason == null,
        leading: Icon(cardIcon(card)),
        title: Text(
          card.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          reason == null ? card.description : '${card.description}\n$reason',
        ),
        onTap: reason == null ? onTap : null,
      ),
    );
  }
}

/// Pyta o potwierdzenie, a dla Selekcjonera także o drużynę rywala.
/// Null = gracz się rozmyślił.
Future<CardChoice?> confirmCard(
  BuildContext context, {
  required SpecialCard card,
  required TournamentGame game,
  required int player,
  required Tournament tournament,
}) {
  final pool = [
    if (card.effect == CardEffect.pick)
      for (final team in game.game.drawPool)
        if (team != game.draw.valueFor(player)) team,
  ];
  return showDialog<CardChoice>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text('Zagrać: ${card.name}?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(card.description),
          const SizedBox(height: 8),
          const Text(
            'Zagranej karty nie odzyskasz.',
            style: TextStyle(color: AppColors.textMuted),
          ),
          if (pool.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('${tournament.nameOf(3 - player)} zagra:'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final team in pool)
                  ActionChip(
                    label: Text(team),
                    onPressed: () =>
                        Navigator.of(context).pop(CardChoice(team)),
                  ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ANULUJ'),
        ),
        if (pool.isEmpty)
          FilledButton(
            onPressed: () => Navigator.of(context).pop(const CardChoice(null)),
            child: const Text('ZAGRYWAM'),
          ),
      ],
    ),
  );
}
