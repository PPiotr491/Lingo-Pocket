# Wymowa słówek i dźwięki odpowiedzi – plan implementacji

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** ▶ na fiszce czyta słówko, a dobra i błędna odpowiedź w quizie i dopasowaniu mają własny dźwięk.

**Architecture:** Pliki `.m4a` leżą w `Lingo/Media` i trafiają do paczki aplikacji automatycznie (folder zsynchronizowany w Xcode). `SoundEffect` (sam Foundation, testowalny) zna nazwy plików i przełącznik z ustawień. `SoundPlayer` odtwarza słówka i efekty dla trzech ekranów.

**Tech Stack:** Swift 5 / SwiftUI, AVFoundation, Swift Testing; Python 3.12, Kokoro 0.9.4, ffmpeg.

**Spec:** `docs/superpowers/specs/2026-12-29-flashcard-audio-design.md`

## Global Constraints
- Branch `flashcard-audio` z `statistics-achievements` (PR #22). Jeden commit po każdym zadaniu, treść po angielsku, z podpisem `Co-Authored-By` i linkiem sesji. Push i PR dopiero w Task 5.
- Nazwa pliku słówka = `audioName` z `data.json`; w paczce aplikacji nazwy muszą być unikalne.
- Przy wyciszonym iPhonie wszystko milczy. Po przeglądzie: `SoundPlayer` ustawia kategorię `.ambient`, żeby nie przerywać muzyki, a film `.soloAmbient`.
- Implementacja zaczyna się dopiero po akceptacji tego planu. Dźwięki są zaakceptowane.

## Review Focus
- Nowe słówko bez nagrania → błąd w `check-data.py`, a nie cichy przycisk (Task 2).
- Plik, do którego nic się nie odwołuje (literówka w nazwie) → błąd w `check-data.py` (Task 2).
- Użytkownik nigdy nie otwierał ustawień → efekty włączone (`effectsAreOnByDefault`, Task 3).
- „Efekty dźwiękowe” wyłączone → brak obu dźwięków, wymowa działa (`effectsFollowSetting`, Task 3, i symulator, Task 5).
- Szybkie stuknięcia ▶ → nowe odtworzenie zastępuje poprzednie, dźwięki się nie nakładają (symulator, Task 5).

---

### Task 1: Pliki dźwiękowe
**Files:** Create: `Lingo/Media/Words/*.m4a` (52), `Lingo/Media/Sounds/correct.m4a`, `Lingo/Media/Sounds/incorrect.m4a`

- [x] Wymowa Kokoro porównana z transkrypcjami wszystkich 52 słówek.
- [x] 52 nagrania, wyrównana głośność, przycięta cisza; sprawdzone rozpoznawaniem mowy.
- [x] „key” i „bus stop” nagrane ponownie; użytkownik wybrał „key” A (tempo 1,0) i „bus stop” B (tempo 0,8).
- [x] `correct`: bez szumu na końcu (0,30 s). `incorrect`: bez ciszy na początku, ciszej (0,74 s). Oryginały MP3 nie są w repo.
- [x] Akceptacja pozostałych dźwięków przez użytkownika.
- [x] Podmień `Lingo/Media/Words/bus_stop.m4a` na wersję B; sprawdź czas trwania (ok. 1,2 s) i liczbę plików (52).
- [x] Commit projektu i planu: `docs: add design and plan for flashcard audio`
- [x] Commit plików: `feat: add word pronunciations and answer sounds`

### Task 2: Kontrola i skrypt do nowych słówek
**Files:** Modify: `Tools/check-data.py`. Create: `Tools/generate-audio.py`, `docs/audio-sources.md`

- [x] `check-data.py`: katalog audio to `../Media` względem podanego `data.json`. Zbiór `audioName` musi być równy zbiorowi plików w `Media/Words`; w `Media/Sounds` muszą być `correct.m4a` i `incorrect.m4a`. Komunikat podaje brakujące i zbędne nazwy.
- [x] Sprawdź, że wykrywa błędy: na kopii bez `apple.m4a` i na kopii z dodatkowym `aple.m4a` kończy się błędem z nazwą pliku; na repo wypisuje `DATA OK`.
- [x] `generate-audio.py`: `uv run Tools/generate-audio.py [audioName ...]` (zależności w nagłówku skryptu, `torch==2.8.0`). Bez argumentów generuje tylko brakujące nagrania, z argumentami nadpisuje podane. Głos `bf_emma`, tempo 0,9, zdanie „Please listen, and repeat after me: …”. Wyjątki w jednym słowniku: `key` („Here is a new English word: …”, 1,0) i `bus_stop` („Listen to the next word, and say it aloud: …”, 0,8).
- [x] Sprawdź: bez argumentów na komplecie plików nic nie zapisuje; dla usuniętego w kopii `apple.m4a` tworzy ten jeden plik.
- [x] `docs/audio-sources.md`: Kokoro-82M (Apache 2.0, głos `bf_emma`); Pixabay „Correct Choice” (freesound_community, 43861) i „Error Notification 08” (Universfield, 206492), Pixabay Content License; co zmieniono.
- [x] Commit: `chore: check word recordings and add a script to generate new ones`

### Task 3: `SoundEffect`
**Files:** Create: `Lingo/DataModel/SoundEffect.swift`, `LingoTests/SoundEffectTests.swift`

**Interfaces – Produces:** `enum SoundEffect: String { case correct, incorrect }` (`rawValue` = nazwa pliku); `static func isEnabled(in defaults: UserDefaults = .standard) -> Bool` (klucz `soundEffectsEnabled`, brak wartości = `true`).

- [x] Testy, najpierw czerwone:

```swift
@Test func effectsAreOnByDefault() { #expect(SoundEffect.isEnabled(in: freshDefaults())) }

@Test func effectsFollowSetting() {
    let defaults = freshDefaults()
    defaults.set(false, forKey: "soundEffectsEnabled")
    #expect(!SoundEffect.isEnabled(in: defaults))
    defaults.set(true, forKey: "soundEffectsEnabled")
    #expect(SoundEffect.isEnabled(in: defaults))
}
```

- [x] Implementacja; `swift test` w WSL zielone (poza starszym `bundledDataDecodes`, który oczekuje 6 lekcji zamiast 7).
- [x] Commit: `feat: add answer sound effects that follow the settings toggle`

### Task 4: `SoundPlayer` i podpięcie ekranów
**Files:** Create: `Lingo/DataModel/SoundPlayer.swift`. Modify: `Lingo/Views/FlashcardsView.swift`, `QuizView.swift`, `MatchingLessonView.swift`, `Lingo/README.md`

**Interfaces – Consumes:** `SoundEffect` z Task 3. **Produces:** `final class SoundPlayer` z `playWord(_ audioName: String)` i `play(_ effect: SoundEffect)`; trzyma jeden `AVAudioPlayer`, brak pliku wypisuje w konsoli.

- [x] Każdy z trzech ekranów ma `@State private var soundPlayer = SoundPlayer()`; znikają `audioPlayer`, `playAudio(for:)` i `playDingSound()`.
- [x] Quiz (`handleSelection`) i dopasowanie (`evaluatePair`): dobra odpowiedź `.correct`, błędna `.incorrect`.
- [x] README: `**Pliki audio do flashcardów**`.
- [x] `check-data.py`, `check-assets.sh`, testy logiki, składnia widoków (`swiftc -frontend -parse`), brak `ding` w kodzie.
- [x] Commit: `feat: play word pronunciations and answer sounds in lessons`

### Task 5: PR
- [ ] Push `flashcard-audio` i PR do `statistics-achievements` (albo do `main`, jeśli PR #21 i #22 są już scalone); opis po polsku, jak w poprzednich.
- [ ] Build w CI przechodzi; błędy poprawiane osobnym commitem.
- [ ] Symulator (zespół): ▶, automatyczna wymowa, oba dźwięki, przełącznik, szybkie stuknięcia. Prawdziwy iPhone: tryb wyciszenia.
