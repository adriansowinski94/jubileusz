import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../domain/awards.dart';
import 'common.dart';

IconData awardIcon(Award award) => switch (award) {
  Award.firstBlood => Icons.flag,
  Award.hatTrick => Icons.filter_3,
  Award.onFire => Icons.local_fire_department,
  Award.giantSlayer => Icons.trending_up,
  Award.goliath => Icons.fitness_center,
  Award.sniper => Icons.gps_fixed,
  Award.misfire => Icons.gps_off,
  Award.shutout => Icons.exposure_zero,
  Award.jackpot => Icons.diamond,
  Award.collector => Icons.category,
  Award.comeback => Icons.replay,
  Award.halftimeKing => Icons.timelapse,
  Award.cardShark => Icons.style,
  Award.reflexes => Icons.bolt,
  Award.lastWord => Icons.sports_score,
};

/// Odznaki obok siebie; opis pojawia się pod nazwą.
class AwardWrap extends StatelessWidget {
  const AwardWrap({
    super.key,
    required this.tournament,
    required this.awards,
    this.showPlayer = false,
  });

  final Tournament tournament;
  final List<EarnedAward> awards;

  /// Dopisuje, kto zdobył odznakę.
  final bool showPlayer;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (:player, :award) in awards)
          Container(
            width: 250,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tournament.colorOf(player)),
            ),
            child: Row(
              children: [
                Icon(
                  awardIcon(award),
                  size: 32,
                  color: tournament.colorOf(player),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        award.label,
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        showPlayer
                            ? tournament.nameOf(player)
                            : award.description,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Karta ze wszystkimi odznakami obu graczy.
class AwardsCard extends StatelessWidget {
  const AwardsCard({super.key, required this.tournament, required this.awards});

  final Tournament tournament;
  final List<EarnedAward> awards;

  @override
  Widget build(BuildContext context) {
    if (awards.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: 'ODZNAKI',
      child: Column(
        children: [
          for (final player in [1, 2])
            if (awards.any((a) => a.player == player)) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  tournament.nameOf(player).toUpperCase(),
                  style: TextStyle(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                    color: tournament.colorOf(player),
                  ),
                ),
              ),
              AwardWrap(
                tournament: tournament,
                awards: [
                  for (final a in awards)
                    if (a.player == player) a,
                ],
              ),
            ],
        ],
      ),
    );
  }
}
