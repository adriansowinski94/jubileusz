import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../domain/cards.dart';

IconData cardIcon(SpecialCard card) => switch (card.effect) {
  CardEffect.redraw => Icons.casino,
  CardEffect.swap => Icons.swap_horiz,
  CardEffect.pick => Icons.how_to_reg,
  CardEffect.doublePot => Icons.savings,
  CardEffect.peek => Icons.visibility,
  CardEffect.steal => Icons.back_hand,
  CardEffect.drawTwo => Icons.library_add,
  CardEffect.block => Icons.shield,
  CardEffect.reflect => Icons.flip,
  null => Icons.auto_awesome,
};

/// Karta specjalna o stałych proporcjach (na TV i do druku).
class CardFace extends StatelessWidget {
  const CardFace({super.key, required this.card, this.printed = false});

  static const size = Size(240, 336);

  final SpecialCard card;

  /// Jasna wersja do druku – oszczędza tusz.
  final bool printed;

  @override
  Widget build(BuildContext context) {
    final accent = card.isReaction ? Colors.lightBlueAccent : AppColors.gold;
    final ink = printed ? Colors.black : Colors.white;
    final frame = printed ? Colors.black : accent;
    return MediaQuery.withNoTextScaling(
      child: SizedBox.fromSize(
        size: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: printed ? Colors.white : AppColors.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: frame, width: 4),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Icon(cardIcon(card), size: 64, color: frame),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    card.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: Center(
                    child: Text(
                      card.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, height: 1.3, color: ink),
                    ),
                  ),
                ),
                Text(
                  card.isReaction ? 'ODPOWIEDŹ' : 'PRZED GRĄ',
                  style: TextStyle(
                    fontSize: 12,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700,
                    color: frame,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
