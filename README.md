# JubileuszApp

Centrum dowodzenia corocznego turnieju gier z okazji rocznicy znajomości (Asinho vs Kokog).
Pełna apka na: Windows (główna, ekran na TV), web (Cloudflare Pages; na iPhonie jako PWA – „Dodaj do ekranu początkowego”) i Android. Telefon może też działać jako pilot (dźwięki, Jokery, karty specjalne). Dane: Supabase.

## Start
```
flutter pub get
copy config.example.json config.json   # uzupełnij URL i klucz Supabase
flutter run -d windows --dart-define-from-file=config.json
flutter run -d chrome  --dart-define-from-file=config.json
```
W Android Studio: Run → Edit Configurations → Additional run args: `--dart-define-from-file=config.json`.

## Przed commitem
```
dart format .
flutter analyze
flutter test
```

## Media (poza repo)
- Windows: `media/` w katalogu projektu
- Web uruchamiany lokalnie: `web/media/`
- Web na Cloudflare Pages: bez mediów (cichy fallback)

## Baza
Skrypty w `supabase/` uruchamiamy ręcznie w Supabase → SQL Editor: najpierw część 1 (zmiana), potem część 2 (test – czerwony komunikat „WYNIK TESTU: OK” to sukces). Odtwarzają całą bazę (darmowy plan nie ma kopii zapasowych).

## Dokumenty
- `MAPA.md` – mapa plików i kluczowych klas.
- `RELEASE_CHECKLIST.md` – procedura wydania.
- `docs/RELEASE_vX.Y.Z.md` – opisy wydań.

## Konto turnieju
Oglądać może każdy, zmieniać tylko zalogowane konto z rolą `host` (nadaje ją `supabase/003_v0.2_turniej.sql`). Konto: Supabase → Authentication → Users.

## Historia wersji
- **0.2.0** – cały turniej od kreatora do mistrza: losowanie gier z limitami, losowania drużyn, Jokery, ruletka na półmetku, pula, wyniki, edytor gier i kategorii, logowanie, zasady w apce.
- **0.1.0** – fundamenty: szkielet, motyw i kolory graczy, Supabase, automatyczne wydania (Windows, web, APK), skrypty bazy.
