# Dopasowanie po filmie i talia fiszek Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Lekcja wideo ze słówkami kończy się dopasowaniem słów z filmu (krok tej samej lekcji), a fiszki to pełna talia ze „Znam” / „Nie znam” i wspólnym ekranem podsumowania.

**Architecture:** Podsumowanie z `MatchingLessonView` wydzielone do `LessonSummaryView`. Logika talii w czystej strukturze `FlashcardDeck`, logika przejścia film → dopasowanie w czystych funkcjach `AppRoute` – obie testowalne bez SwiftUI. `VideoLessonView` dostaje `onContinue`, a `ContentView` podmienia trasę filmu na trasę dopasowania.

**Tech Stack:** Swift 5 / SwiftUI, Observation, Swift Testing (`LingoTests`), `Tools/run-model-checks.sh` (swiftc), Python (sprawdzenie JSON-a).

**Spec:** `docs/superpowers/specs/2026-12-09-video-matching-flashcard-deck-design.md`

## Global Constraints

- Branch `video-matching-flashcards` (z `main` po PR #13 i #14).
- Ekrany lekcji nie znają `ProgressManager` ani `LessonProgressStore` – tylko `onComplete` / `onContinue`.
- Lekcja wideo liczy się raz: film ze słówkami nie woła `onComplete`, ukończenie zgłasza dopasowanie (`markCompleted(lesson)`, 5 słówek).
- Blokada w każdym ekranie: `@State private var hasReportedCompletion = false` z komentarzem „chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta”.
- Napis przycisku po filmie: „Przejdź do lekcji”. Napisy podsumowania 1:1 z dopasowania: „Świetna robota!”, „Ukończyłeś lekcję „…””, „Zakończ lekcję”.
- Statystyki fiszek: „Słówka”, „Od razu”, „Nie znam”. Nagłówek fiszek: „Znasz X z N”.
- Fiszki w kolejności z JSON-a, bez losowania.
- Poza zakresem: audio słówek, podsumowanie quizu, fiszki ze zdaniami, wygląd karty, osobna lekcja dopasowania na liście.
- Swift 5, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, build w CI (`.github/workflows/ios.yml`, przy PR) na iOS 26.
- Na tym komputerze nie ma Swifta: testy `LingoTests` i `Tools/run-model-checks.sh` uruchamia się na maszynie z toolchainem; lokalnie – Python i grep; kompilacja – CI po pushu (push tylko za zgodą użytkownika).

## Review Focus

1. Podwójny tap „Przejdź do lekcji”: dopasowanie otwiera się raz, na stosie nie ma dwóch dopasowań. → testy `continuingTwiceDoesNothing` (Task 5).
2. Film bez słówek albo bez `onContinue`: zostaje „Zakończ lekcję” i lekcja liczy się jak dziś. → test `videoWithoutWordsHasNoNextStep` (Task 5) + gałąź widoku.
3. Wyjście „wstecz” w połowie talii fiszek albo z dopasowania po filmie: brak ukończenia. → recenzja + symulator (Task 4, Task 5).
4. Ta sama karta „Nie znam” kilka razy: „Nie znam” liczy każde dotknięcie, „Od razu” nie spada poniżej 0. → test `sameCardUnknownTwiceCountsTapsNotWords` (Task 3).
5. Duplikaty `id` słówek po dodaniu `word_10`–`word_18`. → `Tools/check-data.py` i ModelChecks (Task 1).

---

### Task 1: Słówka w `les_1` i `les_2`

**Files:**
- Modify: `Lingo/DataModel/data.json`
- Create: `Tools/check-data.py`
- Modify: `Tools/ModelChecks/main.swift`

**Interfaces:**
- Produces: `les_1.words` = `word_1, word_15…word_18`; `les_2.words` = `word_10…word_14` (Task 5 opiera się na tym, że `les_2` ma słówka).

- [ ] **Step 1: Napisz `Tools/check-data.py`** (uruchamiany `python -I Tools/check-data.py Lingo/DataModel/data.json`, kończy się `DATA OK` albo `AssertionError`)

Sprawdza:
- `les_1.words` → `englishTerm` == `["apple", "bread", "cheese", "banana", "tomato"]`, obrazki `["word-apple", "quiz-bread", "quiz-cheese", "quiz-banana", "quiz-tomato"]`;
- `les_2.words` → id `word_10…word_14`, `englishTerm` == `["coffee", "milk", "please", "thank you", "how much"]`, `translation` == `["kawa", "mleko", "proszę", "dziękuję", "ile"]`, `audioName` == `["coffee", "milk", "please", "thank_you", "how_much"]`, wszystkie `imageName == "word-apple"`;
- każde słówko ma dokładnie pola `id, englishTerm, transcription, translation, imageName, audioName`;
- id słówek (`words`) unikalne w całym pliku; id słów quizu (`quiz.words`) unikalne w całym pliku.

- [ ] **Step 2: Uruchom – ma nie przejść**

Run: `python -I Tools/check-data.py Lingo/DataModel/data.json` (na tej maszynie: `/c/Users/Super/AppData/Local/Python/bin/python.exe`)
Expected: `AssertionError` na `les_1`.

- [ ] **Step 3: Dodaj słówka do `data.json`** – wartości i transkrypcje 1:1 ze spec (sekcja „Dane”).

- [ ] **Step 4: Uruchom – ma przejść**

Expected: `DATA OK`

- [ ] **Step 5: ModelChecks** – dopisz po sprawdzeniach `cafe`:
```swift
check(cafe.words.map(\.englishTerm) == ["coffee", "milk", "please", "thank you", "how much"], "słówka z filmu")
check(cats[0].lessons[0].words.count == 5, "Śniadanie: 5 słówek")
let wordIDs = cats.flatMap(\.lessons).flatMap(\.words).map(\.id)
check(Set(wordIDs).count == wordIDs.count, "unikalne id słówek")
```
Run (gdzie jest swiftc): `bash Tools/run-model-checks.sh` → `ALL PASSED`; bez toolchaina – adnotacja.

- [ ] **Step 6: Commit**
```bash
git add Lingo/DataModel/data.json Tools/check-data.py Tools/ModelChecks/main.swift
git commit -m "feat: words for breakfast flashcards and cafe video"
```

---

### Task 2: Wspólne podsumowanie `LessonSummaryView`

**Files:**
- Create: `Lingo/Views/LessonSummaryView.swift`
- Modify: `Lingo/Views/MatchingLessonView.swift` (`summaryView` ok. 155–200, `statBox` ok. 202–215)

**Interfaces:**
- Produces:
  - `struct LessonStat: Identifiable, Equatable { let title: String; let value: String; var id: String { title } }`
  - `struct LessonSummaryView: View { let lessonTitle: String; let stats: [LessonStat]; let onFinish: () -> Void }`

- [ ] **Step 0: Wzorce UI.** `ui-consistency:finding-patterns` dla ekranów lekcji (wzorzec: `MatchingLessonView.summaryView`); checklista w workspace planu, nie w repo.

- [ ] **Step 1: Przenieś `summaryView` + `statBox` do `LessonSummaryView`** 1:1 (układ, czcionki, odstępy, `PrimaryButtonStyle`); kolor ikony `checkmark.seal.fill` = `Color.lingoSuccess` (ta sama wartość co lokalny `successColor`); kafelki z `ForEach(stats)`; przycisk „Zakończ lekcję” woła `onFinish`. `#Preview` z trzema statystykami.

- [ ] **Step 2: `MatchingLessonView`** – w miejscu `summaryView`:
```swift
LessonSummaryView(
    lessonTitle: lesson.title,
    stats: [
        LessonStat(title: "Słówka", value: "\(totalWordsCount)"),
        LessonStat(title: "Skuteczność", value: "\(accuracyPercent)%"),
        LessonStat(title: "Pomyłki", value: "\(mistakesCount)"),
    ]
) {
    // dotychczasowa treść przycisku: blokada hasReportedCompletion, onComplete?(totalWordsCount), dismiss()
}
```
Usuń `summaryView` i `statBox` z `MatchingLessonView`.

- [ ] **Step 3: Grep**

Run: `grep -n "summaryView\|func statBox\|Świetna robota" Lingo/Views/MatchingLessonView.swift; grep -c "Świetna robota" Lingo/Views/LessonSummaryView.swift`
Expected: brak wyników w `MatchingLessonView`, `1` w `LessonSummaryView`.

- [ ] **Step 4: Commit**
```bash
git add Lingo/Views/LessonSummaryView.swift Lingo/Views/MatchingLessonView.swift
git commit -m "refactor: shared lesson summary view"
```

---

### Task 3: `FlashcardDeck`

**Files:**
- Create: `Lingo/DataModel/FlashcardDeck.swift`
- Test: `LingoTests/FlashcardDeckTests.swift`

**Interfaces:**
- Consumes: `Word` (`DataModels.swift`).
- Produces (dokładnie jak w spec):
  ```swift
  struct FlashcardDeck: Equatable {
      init(words: [Word])
      let totalCount: Int
      private(set) var queue: [Word]
      private(set) var knownCount: Int
      private(set) var unknownTaps: Int
      private(set) var repeatedWordIDs: Set<String>
      var currentWord: Word? { get }          // queue.first
      var isFinished: Bool { get }            // totalCount > 0 && queue.isEmpty
      var knownFirstTimeCount: Int { get }    // totalCount - repeatedWordIDs.count
      var progressText: String { get }        // "Znasz 2 z 5"
      var progressValue: Double { get }       // knownCount / totalCount; 0 przy pustej
      mutating func markKnown()               // usuwa bieżącą kartę; pusta talia → nic
      mutating func markUnknown()             // bieżąca na koniec, unknownTaps += 1, id do repeatedWordIDs; pusta → nic
  }
  ```

- [ ] **Step 1: Testy `LingoTests/FlashcardDeckTests.swift`** (pomocnik `words(_ n: Int) -> [Word]` z id `w0…`)

```swift
@Test func startsWithFirstCard() {
    let d = FlashcardDeck(words: words(3))
    #expect(d.currentWord?.id == "w0" && d.progressText == "Znasz 0 z 3" && d.progressValue == 0 && !d.isFinished)
}
@Test func knownRemovesCard() {
    var d = FlashcardDeck(words: words(3)); d.markKnown()
    #expect(d.currentWord?.id == "w1" && d.knownCount == 1 && d.progressText == "Znasz 1 z 3")
}
@Test func unknownMovesCardToEndAndCounts() {
    var d = FlashcardDeck(words: words(3)); d.markUnknown()
    #expect(d.queue.map(\.id) == ["w1", "w2", "w0"] && d.unknownTaps == 1 && d.repeatedWordIDs == ["w0"])
}
@Test func sameCardUnknownTwiceCountsTapsNotWords() {
    var d = FlashcardDeck(words: words(1)); d.markUnknown(); d.markUnknown()
    #expect(d.unknownTaps == 2 && d.repeatedWordIDs.count == 1 && d.knownFirstTimeCount == 0)
}
@Test func lastCardUnknownComesBackImmediately() {
    var d = FlashcardDeck(words: words(1)); d.markUnknown()
    #expect(d.currentWord?.id == "w0" && !d.isFinished)
}
@Test func finishesOnlyWhenAllKnown() {
    var d = FlashcardDeck(words: words(2))
    d.markUnknown(); d.markKnown()
    #expect(!d.isFinished)
    d.markKnown()
    #expect(d.isFinished && d.progressValue == 1.0 && d.knownFirstTimeCount == 1)
}
@Test func emptyDeckIsNotFinished() {
    var d = FlashcardDeck(words: [])
    d.markKnown(); d.markUnknown()
    #expect(d.currentWord == nil && !d.isFinished && d.progressValue == 0 && d.unknownTaps == 0)
}
```

- [ ] **Step 2: RED** – bez toolchaina: `grep -rn "struct FlashcardDeck" Lingo` → brak; z toolchainem: błąd „cannot find 'FlashcardDeck'”.

- [ ] **Step 3: Zaimplementuj `FlashcardDeck`** zgodnie z Interfaces (tylko `Foundation`).

- [ ] **Step 4: GREEN** – testy PASS (lub adnotacja o braku toolchaina + statyczne sprawdzenie sygnatur).

- [ ] **Step 5: Commit**
```bash
git add Lingo/DataModel/FlashcardDeck.swift LingoTests/FlashcardDeckTests.swift
git commit -m "feat: flashcard deck logic"
```

---

### Task 4: `FlashcardsView` z talią i podsumowaniem

**Files:**
- Modify: `Lingo/Views/FlashcardsView.swift`
- Modify: `Lingo/ContentView.swift` (case `.flashcards`)

**Interfaces:**
- Consumes: `FlashcardDeck` (Task 3), `LessonSummaryView`, `LessonStat` (Task 2).
- Produces: `FlashcardsView(lesson: Lesson, onComplete: (() -> Void)? = nil)` (zamiast `currentWord:`).

- [ ] **Step 0: Wzorce UI.** `ui-consistency:finding-patterns` dla nagłówka i przycisków fiszek (wzorzec: nagłówek `MatchingLessonView.progressHeader`); kolory `.blue` → `Theme` tylko w liniach, które i tak się zmieniają (spec: „Zostawione builderowi”).

- [ ] **Step 1: Przebuduj `FlashcardsView`**
- `let lesson: Lesson`, `var onComplete`, `@State private var deck: FlashcardDeck` z `init` (`_deck = State(initialValue: FlashcardDeck(words: lesson.words))`) – raz na wizytę;
- nagłówek: `lesson.title` + `deck.progressText` + `ProgressView(value: deck.progressValue)` (zamiast „Fiszki: Jedzenie” / „38%”);
- karta i audio z `deck.currentWord`; „Znam” → `deck.markKnown()`, „Nie znam” → `deck.markUnknown()`; po każdej zmianie karty `isFlipped = false` (bez animacji obrotu przy zmianie);
- `deck.isFinished` → `LessonSummaryView(lessonTitle: lesson.title, stats: [Słówka = totalCount, Od razu = knownFirstTimeCount, Nie znam = unknownTaps])`, `onFinish` = blokada `hasReportedCompletion` + `onComplete?()` + `dismiss()`;
- `.navigationBarBackButtonHidden(deck.isFinished)` (jak dopasowanie);
- `#Preview` z lekcją `les_1` z `ContentViewModel()`.

- [ ] **Step 2: `ContentView`** – case `.flashcards`: `if lesson.words.isEmpty { dotychczasowy komunikat } else { FlashcardsView(lesson: lesson) { progressStore.markCompleted(lesson) } }`; usuń komentarz „Tymczasowo pierwsze słówko…”.

- [ ] **Step 3: Grep**

Run: `grep -rn "currentWord:" Lingo; grep -n "38%\|Fiszki: Jedzenie\|progressManager" Lingo/Views/FlashcardsView.swift`
Expected: brak wyników.

- [ ] **Step 4: Commit**
```bash
git add Lingo/Views/FlashcardsView.swift Lingo/ContentView.swift
git commit -m "feat: flashcard deck with summary"
```

---

### Task 5: Film → dopasowanie

**Files:**
- Modify: `Lingo/DataModel/AppRoute.swift`
- Modify: `Lingo/Views/VideoLessonView.swift` (`init`, przycisk na dole)
- Modify: `Lingo/ContentView.swift` (case `.video`)
- Test: `LingoTests/RouteMappingTests.swift`

**Interfaces:**
- Consumes: `les_2` ze słówkami (Task 1); `MatchingLessonView(lesson:onComplete:)` (bez zmian sygnatury).
- Produces:
  - `static func nextStep(after lesson: Lesson) -> AppRoute?` – `.matching(lesson)` dla `type == .video && !words.isEmpty`, inaczej `nil` (spec);
  - `static func path(_ path: [AppRoute], continuingFrom lesson: Lesson) -> [AppRoute]` – gdy `path.last == .video(lesson)` i `nextStep(after: lesson)` nie jest nil, zwraca `path` z ostatnim elementem podmienionym na tę trasę; w przeciwnym razie `path` bez zmian. (Decyzja planu: czysta funkcja dla blokady podwójnego tapnięcia ze spec, żeby dało się ją przetestować.)
  - `VideoLessonView(lesson: Lesson, onComplete: (() -> Void)? = nil, onContinue: (() -> Void)? = nil)`.

- [ ] **Step 1: Testy w `RouteMappingTests.swift`** (pomocnik `lesson(_ type:)` dostaje parametr `words: Int = 0`)

```swift
@Test func videoWithWordsContinuesToMatching() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.nextStep(after: l) == .matching(l))
}
@Test func videoWithoutWordsHasNoNextStep() {
    #expect(AppRoute.nextStep(after: lesson(.video)) == nil)
}
@Test func otherLessonTypesHaveNoNextStep() {
    for type in [LessonType.flashcards, .matching, .quiz] {
        #expect(AppRoute.nextStep(after: lesson(type, words: 2)) == nil)
    }
}
@Test func continuingReplacesVideoWithMatching() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.path([.home, .video(l)], continuingFrom: l) == [.home, .matching(l)])
}
@Test func continuingTwiceDoesNothing() {
    let l = lesson(.video, words: 2)
    let once = AppRoute.path([.home, .video(l)], continuingFrom: l)
    #expect(AppRoute.path(once, continuingFrom: l) == once)
}
@Test func continuingIgnoresOtherTop() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.path([.home], continuingFrom: l) == [.home])
}
```

- [ ] **Step 2: RED** – bez toolchaina: `grep -n "nextStep\|continuingFrom" Lingo/DataModel/AppRoute.swift` → brak.

- [ ] **Step 3: Zaimplementuj obie funkcje w `AppRoute`.**

- [ ] **Step 4: `VideoLessonView`** – `onContinue` w `init`; na dole: gdy `!lesson.words.isEmpty && onContinue != nil` → `Button("Przejdź do lekcji") { onContinue?() }` (`PrimaryButtonStyle`, bez `onComplete`, bez `dismiss`); w przeciwnym razie dotychczasowy „Zakończ lekcję”. Zaktualizuj komentarz „później można tu podpiąć przejście do quizu”.

- [ ] **Step 5: `ContentView`** – case `.video`:
```swift
VideoLessonView(
    lesson: lesson,
    onComplete: { progressStore.markCompleted(lesson) },
    onContinue: AppRoute.nextStep(after: lesson) == nil ? nil : {
        path = AppRoute.path(path, continuingFrom: lesson)
    }
)
```

- [ ] **Step 6: Grep** – `grep -n "Przejdź do lekcji" Lingo/Views/VideoLessonView.swift` → 1 wynik; `grep -n "continuingFrom" Lingo/ContentView.swift` → 1 wynik.

- [ ] **Step 7: Testy** – `LingoTests` PASS (gdzie jest toolchain; inaczej adnotacja); `python -I Tools/check-data.py Lingo/DataModel/data.json` → `DATA OK`.

- [ ] **Step 8: Commit**
```bash
git add Lingo/DataModel/AppRoute.swift Lingo/Views/VideoLessonView.swift Lingo/ContentView.swift LingoTests/RouteMappingTests.swift
git commit -m "feat: video lesson continues to matching"
```

- [ ] **Step 9: Weryfikacja końcowa**
- `ui-consistency:verifying` dla `FlashcardsView`, `LessonSummaryView`, `VideoLessonView` wobec checklist z Task 2 i 4.
- Za zgodą użytkownika: push i PR → workflow „iOS build” zielony.
- Symulator: „W kawiarni” → „Przejdź do lekcji” → dopasowanie → „Zakończ lekcję” → lista, „Ukończone”, cel dnia +1 raz; „Śniadanie” z „Nie znam” do końca → podsumowanie; „wstecz” w połowie nic nie zalicza (Review Focus 3).
