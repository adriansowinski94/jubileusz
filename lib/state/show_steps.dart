import '../data/models.dart';
import '../data/tournament_repository.dart';
import '../domain/ai_clip_plan.dart';
import '../domain/awards.dart';
import '../domain/cards.dart';
import '../domain/streak.dart';

/// Jeden element widowiska pokazywany na całym ekranie.
sealed class ShowStep {
  const ShowStep();
}

/// Kto wygrał grę i za ile punktów.
class ResultStep extends ShowStep {
  const ResultStep({
    required this.tournament,
    required this.game,
    required this.streak,
    this.taunt,
    this.awards = const [],
  });

  final Tournament tournament;
  final TournamentGame game;
  final Streak streak;

  /// Docinek dla przegrywającego (tylko przy serii).
  final String? taunt;

  /// Odznaki zdobyte tą grą.
  final List<EarnedAward> awards;
}

/// Półmetek turnieju.
class HalftimeStep extends ShowStep {
  const HalftimeStep(this.state);

  final TournamentState state;
}

/// Film: intro gry albo klip AI.
class VideoStep extends ShowStep {
  const VideoStep(this.path);

  final String path;
}

/// Zagrana karta specjalna z odliczaniem na odpowiedź.
class CardStep extends ShowStep {
  const CardStep({required this.gameId, required this.playId});

  final String gameId;
  final String playId;
}

/// Przejście do ekranu mistrza.
class ChampionStep extends ShowStep {
  const ChampionStep();
}

/// Co pokazać po zmianie stanu turnieju. Liczone z samych danych, więc
/// działa też wtedy, gdy wynik wpisano na innym urządzeniu.
List<ShowStep> showStepsAfter(
  TournamentState? before,
  TournamentState? after, {
  List<String> aiClips = const [],
}) {
  if (before == null ||
      after == null ||
      before.tournament.id != after.tournament.id) {
    return const [];
  }
  final wasDone = {
    for (final g in before.games)
      if (g.done) g.id,
  };
  final fresh = [
    for (final g in after.games)
      if (g.done && !wasDone.contains(g.id)) g,
  ];
  final steps = <ShowStep>[];
  // Kilka gier naraz = powrót po przerwie w internecie, nie nowy wynik.
  if (fresh.length == 1) {
    final game = fresh.first;
    final streak = after.streak;
    final hot = streak.isHot && streak.player == game.winner;
    steps.add(
      ResultStep(
        tournament: after.tournament,
        game: game,
        streak: streak,
        taunt: hot
            ? TrashTalk.line(
                winner: after.tournament.nameOf(streak.player),
                loser: after.tournament.nameOf(3 - streak.player),
                streak: streak.length,
                index: after.playedCount,
              )
            : null,
        awards: _newAwards(before, after),
      ),
    );
    if (after.halftimePending && !before.halftimePending) {
      steps.add(HalftimeStep(after));
    } else {
      final clip = AiClipPlan.build(
        seed: after.tournament.id,
        games: after.games.length,
        clips: aiClips.length,
      )[after.playedCount];
      if (clip != null) steps.add(VideoStep(aiClips[clip]));
    }
  }
  if (after.tournament.finished && !before.tournament.finished) {
    steps.add(const ChampionStep());
  }
  return steps;
}

List<EarnedAward> _newAwards(TournamentState before, TournamentState after) {
  final old = before.awards.toSet();
  return [
    for (final a in after.awards)
      if (!old.contains(a)) a,
  ];
}

/// Świeżo zagrane karty, na które rywal może jeszcze odpowiedzieć.
List<CardStep> cardStepsAfter(TournamentState? before, TournamentState? after) {
  if (before == null ||
      after == null ||
      before.tournament.id != after.tournament.id) {
    return const [];
  }
  Iterable<CardPlay> plays(TournamentState state) =>
      state.games.expand((g) => g.plays);
  final known = {for (final p in plays(before)) p.id};
  return [
    for (final p in plays(after))
      if (p.isPending && !known.contains(p.id))
        CardStep(gameId: p.gameId, playId: p.id),
  ];
}

/// Czy ktoś właśnie zgłosił Jokera w nierozegranej grze.
bool jokerJustPlayed(TournamentState? before, TournamentState? after) {
  if (before == null ||
      after == null ||
      before.tournament.id != after.tournament.id) {
    return false;
  }
  for (final game in after.games) {
    if (game.done) continue;
    final old = before.gameById(game.id);
    if (old == null) continue;
    if ((game.jokerP1 && !old.jokerP1) || (game.jokerP2 && !old.jokerP2)) {
      return true;
    }
  }
  return false;
}
