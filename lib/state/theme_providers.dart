import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import 'tournament_controller.dart';

/// Akcent całej apki: kolor lidera turnieju, a przy remisie złoto.
final accentColorProvider = Provider<Color>((ref) {
  final state = ref.watch(tournamentProvider).value;
  if (state == null) return AppColors.gold;
  final leader = state.standings.leader;
  return leader == 0 ? AppColors.gold : state.tournament.colorOf(leader);
});
