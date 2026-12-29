# MAPA – pliki, klasy, kluczowe funkcje (v0.5.0)

Zawsze najpierw tutaj. Aktualizowana w każdej paczce z kodem.

## lib/domain/ – czysta logika (testy w `test/`), jedyne miejsce z zasadami gry
- `scoring.dart` – `ScoringRules.points` (waga, underdog +1, Joker ×2, przegrany Joker +1), stałe, `bonusLabel`; `GamePoints`.
- `favorite.dart` – `Favorite` (5 poziomów, `value` −2..2 = kolumna `favorite`, kursy, `isUnderdog`, `label`).
- `result_rules.dart` – `ScoreType`, `SubScore`, `ResultRules.evaluate` → `ResultCheck` (zwycięzca, blokada, ostrzeżenie, remis).
- `pot.dart` – `PotRules` (`contribution`, `total`, `forecast`, `format`).
- `draws.dart` – `DrawType`, `DrawResult` (kolumna `draw_result`), `DrawEngine` (`canDraw`, `draw`), `HalftimePrize`.
- `game_picker.dart` – `GamePicker.pick` (losowanie gier z limitami i zaznaczonymi), `PickException`.
- `standings.dart` – `Standings` (punkty, lider, Królowie kategorii, `halftimeAfter`), `PlayedGame`.
- `streak.dart` – `Streak.of` (seria, `hotFrom` = 3), `TrashTalk.line` (docinki).
- `ai_clip_plan.dart` – `AiClipPlan.build` (po których grach film AI).
- `timeline.dart` – `Timeline` (punkty po kolejnych grach, wykres).
- `media_names.dart` – `GameMedia` (nazwy plików gry), `Sfx`, `soundboardSounds`, `aiClipNames`.
- `cards.dart` – `SpecialCard`, `HandCard`, `CardPlay`, `CardsMode`, `CardEffect`, `CardRules` (`problem`, `changeDraw`, `potMultiplier`, czas na odpowiedź), `CardDeck` (rozdanie, dobieranie).
- `pilot_protocol.dart` – `PilotCommand` (telefon → ekran), `PilotReply` (ekran → telefon), `PilotCode` (kod, link).
- `awards.dart` – `Award` (15 odznak), `AwardRules.earned`.
- `pace.dart` – `Pace` (czas gry, prognoza końca).
- `rivalry.dart` – `Rivalry` (bilans ze wszystkich turniejów).
- `simulation.dart` – `Simulation.play` (losowe wyniki próbnego turnieju).
- `csv.dart` – `buildCsv`.
- `rules_text.dart` – `buildRules`, `buildRulesExamples` (tekst zasad liczony ze stałych).

## lib/data/
- `models.dart` – `GameCategory`, `Player`, `Game` (`toRow`), `Tournament`, `TournamentGame`.
- `catalog_repository.dart` – pula gier, kategorie, gracze.
- `tournament_repository.dart` – `TournamentState` (Jokery, pula, półmetek, `lastPlayed`), `NewTournament`, `TournamentRepository` (`fetchCurrent`, `create`, `saveResult`, `undo`, `setJoker`, `saveDraw`, `saveHalftime`, `addTieBreak`, `setChampion`, `syncStatus`, `log`).
- `card_repository.dart` – `CardRepository`: talia, tajne ręce, `play`, `react`, `activate`, `remove`, wykonanie efektów.
- `errors.dart` – `AppException`, `friendlyError` (komunikaty po polsku).
- `TournamentState.playedInOrder`, `streak`, `timeline`, `awards`, `pace` – kolejność grania, seria, wykres, odznaki, tempo.
- `TournamentRepository.fetchHistory`, `simulate` – historia (bez próbnych), symulacja.
- `supabase_providers.dart` – klient, repozytoria, `gamesProvider`, `categoriesProvider`, `playersProvider`.

## lib/services/
- `media_files.dart` → `_io` / `_stub` – skan folderu, `openMediaFile`, `mediaImage`, `mediaSupported` (tylko Windows).
- `settings_store.dart` – `SettingsStore`, `AppSettings` (shared_preferences, to samo API co sesja Supabase).
- `tv_window.dart` – `TvWindow.setTvMode` → kanał `jubileusz/window` w `windows/runner/flutter_window.cpp`.
- `save_file.dart` – `saveFile`, `canSaveFiles`; `diploma_pdf.dart` – `saveDiplomaPdf`, `savePagesPdf`; `tournament_csv.dart` – eksport.

## lib/state/
- `settings_provider.dart` – `settingsProvider`, `tvModeProvider`.
- `media_provider.dart` – `MediaLibrary`, `mediaLibraryProvider` (folder zapisany albo znaleziony sam).
- `sound_player.dart` – `SoundPlayer` (podkład w pętli + jeden efekt), `soundPlayerProvider`.
- `card_table.dart` – `CardTable`: zagrywanie i odliczanie na odpowiedź (urządzenia z rolą host).
- `pilot_host.dart` – `PilotHost`: ekran główny, miejsca telefonów, wykonywanie zleceń, wysyłka kart tylko właścicielowi.
- `pilot_client.dart` – `PilotClient`: telefon, łączenie, ping, zlecenia.
- `break_controller.dart` – `breakProvider` (przerwa na tym ekranie).
- `show_steps.dart` – `ShowStep`, `showStepsAfter` (co pokazać po zmianie turnieju), `jokerJustPlayed`.
- `show_controller.dart` – kolejka widowiska `showProvider`.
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
- `champion/champion_screen.dart`, `diploma.dart` – finał, konfetti, dyplom.
- `history/history_screen.dart` – historia, bilans, szczegóły turnieju.
- `tournament/pace_card.dart`, `trial_card.dart` – tempo, próbny turniej.
- `settings/settings_screen.dart` – folder mediów, głośność, filmy, tryb TV.
- `results/score_chart.dart` – wykres przebiegu.
- `pilot/pilot_screen.dart` – pilot (kod, wybór gracza, Joker); `pilot_cards.dart` – karty i odpowiedź; `pilot_sounds.dart` – dźwięki.
- `cards/cards_screen.dart` – talia i edycja; `cards_print_screen.dart` – kartki PDF.
- `game/card_section.dart` – karty w grze, zagranie bez telefonu.

## lib/app, lib/core, lib/widgets
- `app/` – `app.dart`, `router.dart` (`/`, `/logowanie`, `/nowy`, `/turniej`, `/gra/:id`, `/wyniki`, `/mistrz`, `/historia`, `/historia/:id`, `/pula`, `/ustawienia`, `/karty`, `/karty/druk`, `/pilot?kod=`), `theme.dart` (`AppColors`, `buildTheme`), `config_error_app.dart`.
- `core/` – `config.dart` (`AppConfig`, `version` = pubspec), `player_palette.dart` (kolory, `onColorFor`, `colorFromHex`), `category_icons.dart`.
- `widgets/show/` – `show_overlay.dart` (nad całą apką: wydarzenia, F11, Esc, klawisze soundboardu), `card_view.dart` (zagrana karta), `break_view.dart` (przerwa), `result_view.dart`, `video_view.dart`, `confetti.dart`, `soundboard.dart`.
- `widgets/media_folder.dart` – wybór folderu mediów; `phones_dialog.dart` – QR i telefony; `qr_code.dart`; `card_face.dart` – wygląd karty; `award_chip.dart` – odznaki; `card_picker.dart` – wybór i potwierdzenie.
- `widgets/` – `common.dart` (`AppPage`, `SectionCard`, `JokerDots`, `AsyncView`, `ReadOnlyNotice`, `guard`, `confirm`, `showMessage`), `rules_dialog.dart`, `score_board.dart`, `favorite_picker.dart`, `number_stepper.dart`.

## test/
- `show_rules_test.dart`, `show_steps_test.dart` – serie, filmy AI, media, kolejka widowiska.
- `awards_test.dart`, `history_test.dart` – odznaki, tempo, bilans, symulacja, CSV.
- `cards_test.dart`, `pilot_protocol_test.dart` – karty, wiadomości pilota.
- `scoring_test.dart`, `result_rules_test.dart`, `draws_test.dart` (losowania, wybór gier, tabela), `tournament_state_test.dart` (odczyt z bazy, Jokery, pula, wersja = pubspec), `player_palette_test.dart`, `widget_test.dart`.

## supabase/ (uruchamiane ręcznie w SQL Editor)
- `000_schemat.sql`, `001_pula_gier_2026.sql` – odtworzenie bazy od zera; `002` – zawarty w 003.
- `003_v0.2_turniej.sql` – faworyci, rola `host` i RLS (odczyt wszyscy, zapis host), przycinanie logów.
- `004_v0.4_pilot_karty.sql` – `cards`, `card_hands` (czyta tylko host), `card_plays`, `tournaments.cards_mode`, `tournaments.is_test`, 14 nowych gier.

## Pozostałe
- `.github/workflows/` – `ci.yml` (format, analyze, test), `release.yml` (tag → instalator Windows, APK → Release → web), `web.yml` (Cloudflare Pages).
- `windows/installer/jubileusz.iss` – instalator (Inno Setup).
- `RELEASE_CHECKLIST.md`, `docs/RELEASE_vX.Y.Z.md`, `README.md`, `config.example.json`.
