# Połączenie ukończenia lekcji ze streakiem Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Jedno ukończenie lekcji (fiszki, wideo, dopasowanie) zaznacza „Ukończone” na liście i liczy się do celu dnia i serii.

**Architecture:** Ekrany lekcji zgłaszają ukończenie tylko przez `onComplete`. `ContentView` zamienia je na `LessonProgressStore.markCompleted(lesson)`, a store przez hook przekazuje liczbę słówek do `ProgressManager.completeLesson`. Podpięcie hooka to metoda store'a, więc da się je przetestować bez SwiftUI.

**Tech Stack:** Swift / SwiftUI, Observation, Swift Testing (lokalny harness SwiftPM na Windows).

**Spec:** `docs/superpowers/specs/2026-12-09-lesson-completion-streak-design.md`

## Global Constraints

- Ekrany lekcji (`FlashcardsView`, `VideoLessonView`, `MatchingLessonView`) nie znają `ProgressManager` ani `LessonProgressStore`.
- Liczy się każde ukończenie, także powtórka; liczba słówek to zawsze `lesson.words.count`.
- Blokada w ekranie: `@State private var hasReportedCompletion = false` z komentarzem „chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta”.
- Quiz bez zmian (dalej `progressManager.completeLesson` bezpośrednio).
- `ProgressManager` bez zmian.
- Kompilacja na iOS 26 (CI); projekt: Swift 5, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`.

## Review Focus

1. Podwójny tap „Zakończ lekcję” / „Znam” przed zamknięciem ekranu: liczy się raz (blokada w ekranie). → SwiftUI, sprawdzić w recenzji i na symulatorze (Task 2, Step 5).
2. Powtórka ukończonej lekcji: znów +1 do celu dnia, „Ukończone” zostaje, store ma id raz. → test w Task 1.
3. Lekcja bez słówek (wideo): zalicza lekcję z `wordsCount: 0`, nie pomija jej. → test w Task 1.
4. Hook podpięty przed pierwszym ukończeniem i nie dubluje się przy ponownym `onAppear` (każde podpięcie zastępuje poprzednie). → test w Task 1.
5. Żadne ukończenie nie liczy się dwa razy (callback + bezpośrednie wywołanie): poza `HomeView` i `QuizView` nikt w `Lingo/Views` nie odwołuje się do `progressManager`. → grep w Task 2, Step 4.

---

### Task 1: Podpięcie hooka w store

**Files:**
- Modify: `Lingo/DataModel/LessonProgressStore.swift`
- Test: `LingoTests/LessonProgressStoreTests.swift`

**Interfaces:**
- Consumes: istniejące `LessonProgressStore.markCompleted(_:)`, `onCompleted`.
- Produces: `func reportCompletions(to completeLesson: @escaping (_ wordsCount: Int) -> Void)` – ustawia `onCompleted` tak, by przy każdym `markCompleted(lesson)` wołać `completeLesson(lesson.words.count)`; kolejne wywołanie zastępuje poprzednie.

- [ ] **Step 0: Harness.** Odtworzyć lokalny runner z kopii `C:\Users\Piotrek\AppData\Local\Temp\claude\859fb4db133ed846\29fba344-fa0c-4524-9718-39a9f451a95f\scratchpad\run-tests.sh` do workspace planu (git-ignored); kopiuje `DataModels.swift`, `LessonProgressStore.swift`, `AppRoute.swift`, `LingoTests/*.swift`, `data.json` i uruchamia `swift test` z ustawieniami izolacji projektu. Bez zmian w repo.
- [ ] **Step 1: Write the failing tests** w `LessonProgressStoreTests.swift` (helper lekcji z parametrem liczby słówek):
  - `reportCompletionsPassesWordCount`: lekcja z 3 słówkami, `markCompleted` → zgłoszone `[3]`.
  - `repeatCompletionReportsAgain`: dwa `markCompleted` tej samej lekcji → zgłoszone `[3, 3]`, `completedIDs == ["les_1"]`.
  - `lessonWithoutWordsReportsZero`: lekcja bez słówek → zgłoszone `[0]`.
  - `reconnectReplacesPreviousReceiver`: `reportCompletions` dwa razy (odbiorca A, potem B), jedno `markCompleted` → A dostał `[]`, B dostał `[3]`.
- [ ] **Step 2: Run, expect FAIL** („has no member 'reportCompletions'”): `<workspace>/run-tests.sh`
- [ ] **Step 3: Implement** `reportCompletions(to:)` w `LessonProgressStore.swift`; zaktualizować komentarz przy `onCompleted` (już nie „nieużywany”, podpinany przez `reportCompletions`).
- [ ] **Step 4: Run, expect PASS** (wszystkie testy, w tym 18 istniejących).
- [ ] **Step 5: Commit** `feat: connect lesson completion to progress counter`

### Task 2: Ekrany lekcji na `onComplete` i podpięcie w `ContentView`

**Files:**
- Modify: `Lingo/Views/FlashcardsView.swift`, `Lingo/Views/VideoLessonView.swift`, `Lingo/Views/MatchingLessonView.swift`
- Modify: `Lingo/ContentView.swift`
- Modify: `Lingo/README.md`

**Interfaces:**
- Consumes: `LessonProgressStore.reportCompletions(to:)` (Task 1), `ProgressManager.completeLesson(wordsCount:)`.
- Produces: `FlashcardsView(currentWord:onComplete:)` i `VideoLessonView(lesson:onComplete:)` z `var onComplete: (() -> Void)? = nil`; `MatchingLessonView` bez zmiany sygnatury.

- [ ] **Step 1: Ekrany.** W `FlashcardsView` i `VideoLessonView`: usunąć `@EnvironmentObject var progressManager` (i `.environmentObject(ProgressManager())` z ich `#Preview`), zmienić `isCompleted` na `hasReportedCompletion` z komentarzem z Global Constraints, w przycisku („Znam” / „Zakończ lekcję”) zamiast `progressManager.completeLesson(...)` wołać `onComplete?()`. `VideoLessonView` ma własny `init(lesson:)` – dodać do niego `onComplete` z domyślnym `nil`. W `MatchingLessonView` dodać `hasReportedCompletion` i warunek wokół `onComplete?(totalWordsCount)` w „Zakończ lekcję”.
- [ ] **Step 2: `ContentView`.** Dodać `@EnvironmentObject private var progressManager: ProgressManager` (dostarcza go `LingoApp`). Na `NavigationStack` w `.onAppear` wywołać `progressStore.reportCompletions { progressManager.completeLesson(wordsCount: $0) }`. W `navigationDestination`: `.flashcards` → `FlashcardsView(currentWord: word) { progressStore.markCompleted(lesson) }`, `.video` → `VideoLessonView(lesson: lesson) { progressStore.markCompleted(lesson) }`; `.matching` zostaje.
- [ ] **Step 3: README.** Notatkę przy „Wybieranie 'celu na dziś'…” zastąpić jednym zdaniem: ukończenie lekcji z listy idzie przez `onComplete` → `LessonProgressStore.markCompleted` → `ProgressManager.completeLesson` (podpięte w `ContentView`); powtórka liczy się do celu dnia. Notatki o quizie nie ruszać.
- [ ] **Step 4: Verify (bez SwiftUI na Windows).**
  - `grep -rn "progressManager" Lingo/Views` → trafienia tylko w `HomeView.swift` i `QuizView.swift`.
  - `grep -rn "isCompleted" Lingo/Views/FlashcardsView.swift Lingo/Views/VideoLessonView.swift Lingo/Views/MatchingLessonView.swift` → brak trafień (poza `isCompleted:` jako parametrem w `LessonListView`, którego tu nie ma).
  - `<workspace>/run-tests.sh` → PASS.
  - Build SwiftUI: CI po pushu (`gh run watch`), bo lokalnie się nie da.
- [ ] **Step 5: Manual check (symulator, Mac):** cel dnia 0 z 5 → „Na targu” do końca + „Zakończ lekcję” → lista: „Ukończone”; Home: 1 z 5. Ponownie „Na targu” → 2 z 5. „W kawiarni” → „Zakończ lekcję” → „Ukończone” i 3 z 5. Szybki podwójny tap → +1.
- [ ] **Step 6: Commit** `feat: report lesson completion through ContentView`
