# MAPA – pliki, klasy, kluczowe funkcje (v0.1.0)

Zawsze najpierw tutaj. Aktualizowana w każdej paczce z kodem.

## lib/
- `main.dart` – start: brak configu → `ConfigErrorApp`; inaczej `Supabase.initialize(url, publishableKey)` → `ProviderScope(JubileuszApp)`.
- `app/app.dart` – `JubileuszApp`: `MaterialApp.router`, motyw z `accentColorProvider`, płynna zmiana motywu (600 ms).
- `app/router.dart` – `routerProvider` (go_router): `/` → `HomeScreen`, `/pilot` → `PilotScreen`.
- `app/theme.dart` – `AppColors` (tło, powierzchnie, złoto, tekst wyciszony), `buildTheme(accent)` – ciemny motyw M3 z akcentem.
- `app/config_error_app.dart` – `ConfigErrorApp`: komunikat o braku `config.json`.
- `core/config.dart` – `AppConfig`: `SUPABASE_URL`, `SUPABASE_KEY`, `APP_NAME` z `--dart-define-from-file`, `isConfigured`.
- `core/player_palette.dart` – `PlayerColor` (`hex`, `onColor` – czarny/biały tekst), `PlayerPalette.all` (8 kolorów), `byHex`.
- `state/theme_providers.dart` – `AccentColor` (Notifier) / `accentColorProvider`: akcent apki (docelowo kolor lidera).
- `data/supabase_providers.dart` – `supabaseProvider`, `gamePoolCountProvider` (test połączenia: liczba aktywnych gier).
- `features/home/home_screen.dart` – `HomeScreen`: ekran kontrolny (połączenie z bazą, podgląd kolorów, przejście do pilota).
- `features/pilot/pilot_screen.dart` – `PilotScreen`: zaślepka (etap 6).

## test/
- `widget_test.dart` – `ConfigErrorApp` bez konfiguracji.
- `player_palette_test.dart` – paleta: 8 unikalnych kolorów, hex, `byHex`, kontrast tekstu.

## supabase/ (uruchamiane ręcznie w SQL Editor)
- `000_schemat.sql` – tabele, indeksy, triggery `updated_at`, RLS, Realtime (idempotentny; backup schematu).
- `001_pula_gier_2026.sql` – kategorie, gracze, 25 gier z 2026 r. (bez nadpisywania istniejących).
- `002_event_log_przycinanie.sql` – trigger `trg_event_log_trim`: usuwa logi starsze niż 30 dni.

## Pozostałe
- `.github/workflows/ci.yml` – push/PR: format, analyze, test (Linux).
- `.github/workflows/release.yml` – tag `v*`: test (opis wydania + wersja) → build Windows / APK → GitHub Release (opis z `docs/`) → `web.yml`.
- `.github/workflows/web.yml` – build web + wysyłka na Cloudflare Pages (ręcznie Run workflow albo z wydania).
- `.github/dependabot.yml` – miesięczne, zgrupowane aktualizacje.
- `RELEASE_CHECKLIST.md`, `docs/RELEASE_vX.Y.Z.md`, `README.md`, `config.example.json`.
