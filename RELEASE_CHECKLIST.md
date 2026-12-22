# Wydanie – lista kontrolna

Wydań robimy mało (przed turniejem i po większych etapach) – limit GitHub Actions jest wspólny z DartGarage. Jedno wydanie ≈ 25 centów z miesięcznej puli (build Windows liczy się ×2).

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
Opcjonalnie uruchom `build\windows\x64\runner\Release\jubileusz.exe`.

## 3. Commit
```
git add pubspec.yaml docs/RELEASE_vX.Y.Z.md README.md
git commit -m "Wydanie vX.Y.Z"
git push
```
Poczekaj na zielone CI.

## 4. Wydanie próbne (gdy są większe zmiany)
```
git tag vX.Y.Z-rc.1
git push origin vX.Y.Z-rc.1
```
Actions → Release: test → Windows / web / APK → pre-release na GitHubie. Sprawdź: zip Windows (rozpakuj i uruchom), APK (zainstaluj na telefonie).
Kolejna próba: `-rc.2` (tagów nie przesuwamy, bez `--force`).

## 5. Wydanie
```
git tag vX.Y.Z
git push origin vX.Y.Z
```
Releases: 3 pliki (Windows zip, web zip, APK). Zbędne pre-release można usunąć ręcznie na GitHubie.

## Gdy wydanie się wysypie
- Etap `test` sprawdza najpierw opis wydania i wersję w `pubspec.yaml` – popraw, commit, nowy tag `-rc.N`.
- Błąd buildu: skopiuj log czerwonego kroku do Claude.
