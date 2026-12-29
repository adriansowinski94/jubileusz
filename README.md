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

## Media
Filmy, muzyka i zdjęcia nie są w repo. Wersja Windows szuka folderu `media` obok apki i w folderach nad nią, a gdy go nie ma, wskazujesz go raz w Ustawieniach. Nazwy dla gry nr N: `introN.mp4`, `tloN.jpg`, `gra_N.jpg`, `beatN.mp3` (kolumna `games.media` może je nadpisać).

## Piloty
Ekran główny (zalogowany) → Telefony → kod QR. Telefon otwiera wersję web `/#/pilot?kod=…`, wybiera gracza i wysyła zlecenia przez Supabase Realtime (broadcast `pilot-KOD`). Zapisuje tylko ekran główny, telefon nie ma konta.

## Historia wersji
- **0.5.0** – piloty na telefonach (QR), tajne karty specjalne z Tarczą i Lustrem, kartki do druku, odznaki, historia i bilans, tempo z prognozą końca, przerwy, próbny turniej, eksport do Excela, 14 nowych gier, instalator w `C:\Jubileusz`. (0.4.0 nie było wydane osobno).
- **0.3.0** – widowisko: intra, podkład, filmy AI, serie, ekran wyniku, finał z dyplomem PDF, wykres, soundboard, tryb TV (F11), ustawienia, instalator Windows.
- **0.2.0** – cały turniej od kreatora do mistrza: losowanie gier z limitami, losowania drużyn, Jokery, ruletka na półmetku, pula, wyniki, edytor gier i kategorii, logowanie, zasady w apce.
- **0.1.0** – fundamenty: szkielet, motyw i kolory graczy, Supabase, automatyczne wydania (Windows, web, APK), skrypty bazy.
