# MAPA – pliki, klasy, kluczowe funkcje (v0.2.0)

Zawsze najpierw tutaj. Aktualizowana w każdej paczce z kodem.

## lib/domain/ – czysta logika (testy w `test/`), jedyne miejsce z zasadami gry
- `scoring.dart` – `ScoringRules.points` (waga, underdog +1, Joker ×2, przegrany Joker +1), stałe, `bonusLabel`; `GamePoints`.
- `favorite.dart` – `Favorite` (5 poziomów, `value` −2..2 = kolumna `favorite`, kursy, `isUnderdog`, `label`).
- `result_rules.dart` – `ScoreType`, `SubScore`, `ResultRules.evaluate` → `ResultCheck` (zwycięzca, blokada, ostrzeżenie, remis).
- `pot.dart` – `PotRules` (`contribution`, `total`, `forecast`, `format`).
- `draws.dart` – `DrawType`, `DrawResult` (kolumna `draw_result`), `DrawEngine` (`canDraw`, `draw`), `HalftimePrize`.
- `game_picker.dart` – `GamePicker.pick` (losowanie gier z limitami i zaznaczonymi), `PickException`.
- `standings.dart` – `Standings` (punkty, lider, Królowie kategorii, `halftimeAfter`), `PlayedGame`.
- `rules_text.dart` – `buildRules`, `buildRulesExamples` (tekst zasad liczony ze stałych).

## lib/data/
- `models.dart` – `GameCategory`, `Player`, `Game` (`toRow`), `Tournament`, `TournamentGame`.
- `catalog_repository.dart` – pula gier, kategorie, gracze.
- `tournament_repository.dart` – `TournamentState` (Jokery, pula, półmetek, `lastPlayed`), `NewTournament`, `TournamentRepository` (`fetchCurrent`, `create`, `saveResult`, `undo`, `setJoker`, `saveDraw`, `saveHalftime`, `addTieBreak`, `setChampion`, `syncStatus`, `log`).
- `errors.dart` – `AppException`, `friendlyError` (komunikaty po polsku).
- `supabase_providers.dart` – klient, repozytoria, `gamesProvider`, `categoriesProvider`, `playersProvider`.

## lib/state/
- `tournament_controller.dart` – `tournamentProvider` (bieżący turniej, Realtime, `run` = zapis + odświeżenie).
- `auth_providers.dart` – `authUserProvider`, `isHostProvider` (rola `host`).
- `theme_providers.dart` – `accentColorProvider` (kolor lidera, remis = złoto).

## lib/features/
- `home/home_screen.dart` – strona startowa, przycisk ZASADY PUNKTACJI, logowanie, wersja.
- `login/login_screen.dart` – konto turnieju.
- `setup/setup_screen.dart` – kreator (gracze → gry → start).
- `tournament/tournament_screen.dart` – panel, siatka gier, boost, menu (cofnij, usuń); `halftime_card.dart` – ruletka; `tie_break_card.dart` – dogrywka.
- `game/game_screen.dart` – gra, Jokery, wynik; `draw_panel.dart` – maszyna losująca; `result_editor.dart` – wpisywanie wyniku.
- `results/results_screen.dart` – mistrz, Królowie kategorii, tabela.
- `pool/pool_screen.dart`, `game_editor.dart`, `category_dialog.dart` – pula gier i kategorie.
- `pilot/pilot_screen.dart` – zaślepka (v0.4).

## lib/app, lib/core, lib/widgets
- `app/` – `app.dart`, `router.dart` (`/`, `/logowanie`, `/nowy`, `/turniej`, `/gra/:id`, `/wyniki`, `/pula`, `/pilot`), `theme.dart` (`AppColors`, `buildTheme`), `config_error_app.dart`.
- `core/` – `config.dart` (`AppConfig`, `version` = pubspec), `player_palette.dart` (kolory, `onColorFor`, `colorFromHex`), `category_icons.dart`.
- `widgets/` – `common.dart` (`AppPage`, `SectionCard`, `JokerDots`, `AsyncView`, `ReadOnlyNotice`, `guard`, `confirm`, `showMessage`), `rules_dialog.dart`, `score_board.dart`, `favorite_picker.dart`, `number_stepper.dart`.

## test/
- `scoring_test.dart`, `result_rules_test.dart`, `draws_test.dart` (losowania, wybór gier, tabela), `tournament_state_test.dart` (odczyt z bazy, Jokery, pula, wersja = pubspec), `player_palette_test.dart`, `widget_test.dart`.

## supabase/ (uruchamiane ręcznie w SQL Editor)
- `000_schemat.sql`, `001_pula_gier_2026.sql` – odtworzenie bazy od zera; `002` – zawarty w 003.
- `003_v0.2_turniej.sql` – faworyci, rola `host` i RLS (odczyt wszyscy, zapis host), przycinanie logów.

## Pozostałe
- `.github/workflows/` – `ci.yml` (format, analyze, test), `release.yml` (tag → Windows, APK → Release → web), `web.yml` (Cloudflare Pages).
- `RELEASE_CHECKLIST.md`, `docs/RELEASE_vX.Y.Z.md`, `README.md`, `config.example.json`.
