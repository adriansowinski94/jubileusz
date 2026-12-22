# Wydanie – lista kontrolna

Wydań robimy mało (przed turniejem i po większych etapach), bez wydań próbnych – limit GitHub Actions jest wspólny z DartGarage. Jedno wydanie ≈ 25 centów z miesięcznej puli (build Windows liczy się ×2).

## 1. Przygotowanie
- [ ] Wszystkie paczki zacommitowane, CI na `main` zielone.
- [ ] Supabase: projekt `jubileusz` aktywny (jeśli uśpiony: Dashboard → Resume project), skrypty z `supabase/` uruchomione.
- [ ] `pubspec.yaml`: `version: X.Y.Z+N` (N = poprzednie + 1).
- [ ] `docs/RELEASE_vX.Y.Z.md`: pierwsza linia = tytuł, niżej lista zmian (trafia na GitHuba).
- [ ] `README.md`: historia wersji uzupełniona.

## 2. Sprawdzenie lokalne
```
dart format .
flutter analyze
flutter test
flutter build windows --release --dart-define-from-file=config.json
```
Uruchom `build\windows\x64\runner\Release\jubileusz.exe` i przeklikaj najważniejsze ekrany.

## 3. Commit
```
git add pubspec.yaml docs/RELEASE_vX.Y.Z.md README.md
git commit -m "Wydanie vX.Y.Z"
git push
```
Poczekaj na zielone CI.

## 4. Wydanie
```
git tag vX.Y.Z
git push origin vX.Y.Z
```
Actions → Release: test → Windows / APK → GitHub Release → Web (Cloudflare Pages).
- Releases: 2 pliki (instalator `JubileuszApp-Setup-vX.Y.Z.exe`, APK).
- Web: https://jubileusz.pages.dev (albo nazwa projektu z `web.yml`) – odśwież, sprawdź wersję.

## Web bez wydania
Poprawka tylko w wersji web: Actions → Web → Run workflow (gałąź `main`). Koszt ≈ 3–4 min Linuksa.

## Gdy wydanie się wysypie
- Etap `test` sprawdza najpierw opis wydania i wersję w `pubspec.yaml` – popraw, commit, nowy numer wersji (tagów nie przesuwamy, bez `--force`).
- Błąd buildu albo wysyłki web: skopiuj log czerwonego kroku do Claude.
