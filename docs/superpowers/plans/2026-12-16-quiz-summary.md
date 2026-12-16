# Podsumowanie quizu – plan implementacji

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Po ostatnim pytaniu quiz pokazuje ekran podsumowania (kopia układu z `MatchingLessonView`) zamiast od razu zamykać lekcję.

**Architecture:** Wynik (`mistakesCount`, `accuracyPercent`) liczy `QuizSession` – czysta struktura z testami. `QuizView` dostaje stan `isQuizFinished` i prywatne `summaryView`/`statBox` skopiowane z dopasowywania; zapis ukończenia przenosi się na przycisk „Zakończ lekcję” w podsumowaniu.

**Tech Stack:** Swift, SwiftUI, Swift Testing (`import Testing`).

**Spec:** `docs/superpowers/specs/2026-12-16-quiz-summary-design.md`

## Global Constraints

- Branch: `lesson-summaries-merge`.
- Kod podsumowania jest świadomie powielony (kopia z `MatchingLessonView`) – bez wspólnego komponentu, bez zmian w innych lekcjach.
- Teksty: „Świetna robota!”, „Ukończyłeś lekcję „\(lesson.title)””, kafelki „Pytania”, „Skuteczność”, „Pomyłki”, przycisk „Zakończ lekcję”; przycisk na ostatnim pytaniu nadal „Zakończ quiz”.
- Kolor ikony: `Color.lingoSuccess`. Tło ekranu quizu (`Color(hex: "F5F7FC")`) bez zmian.
- Na Windowsie nie ma toolchaina Swift. CI (`.github/workflows/ios.yml`) tylko buduje aplikację (na PR) – nie uruchamia `LingoTests`, bo projekt nie ma targetu testowego. Testy: Xcode na Macu po dodaniu targetu albo lokalny harness SwiftPM z kopią `Lingo/DataModel/*.swift` i `LingoTests/*.swift`. Bez toolchaina: zaznaczyć w raporcie taska „testy nieuruchomione” i iść dalej.

## Review Focus

- Wszystkie odpowiedzi błędne → podsumowanie pokazuje 0% i liczbę pomyłek = liczbie pytań (test `allWrongGivesZeroAccuracy`, Task 1).
- Skuteczność niecałkowita (2 z 3) → zaokrąglona do 67% (test `accuracyIsRounded`, Task 1).
- Pusty quiz → brak podsumowania (zostaje `emptyStateView`), `accuracyPercent == 0` bez dzielenia przez zero (test `emptyQuizHasZeroAccuracy`, Task 1).
- Ponowny wybór opcji w tym samym pytaniu nie dolicza pomyłki (test `selectingAgainDoesNotAddMistake`, Task 1).
- Wyjście z podsumowania gestem/„Wstecz” bez zapisu ukończenia → zablokowane `navigationBarBackButtonHidden(isQuizFinished)`; podwójne „Zakończ lekcję” → jedno `onComplete` dzięki `hasReportedCompletion` (sprawdzenie ręczne, Task 2).

---

### Task 1: Wynik quizu w `QuizSession`

**Files:**
- Modify: `Lingo/DataModel/QuizSession.swift`
- Test: `LingoTests/QuizSessionTests.swift`

**Interfaces:**
- Produces:
  - `QuizSession.mistakesCount: Int` – `private(set) var`, zwiększane w `select(_:)` przy błędnej odpowiedzi.
  - `QuizSession.accuracyPercent: Int` – computed: `Int((Double(correctCount) / Double(questions.count) * 100).rounded())`, `0` gdy `questions.isEmpty`.

- [ ] **Step 1: Dopisz failing testy** w nowej sekcji `// MARK: - Wynik` w `LingoTests/QuizSessionTests.swift` (helpery `pool(_:)`, `wrongOption(in:)` już są):

```swift
@Test func wrongAnswerCountsAsMistake() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s))
    #expect(s.mistakesCount == 1 && s.correctCount == 0)
}

@Test func selectingAgainDoesNotAddMistake() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s))
    s.select(wrongOption(in: s))
    s.select(s.currentQuestion!.answer)
    #expect(s.mistakesCount == 1 && s.correctCount == 0)
}

@Test func accuracyIsRounded() {
    // 2 poprawne z 3 → 66,67% → 67
    var s = QuizSession(words: pool(3))
    s.select(s.currentQuestion!.answer); s.advance()
    s.select(s.currentQuestion!.answer); s.advance()
    s.select(wrongOption(in: s))
    #expect(s.accuracyPercent == 67 && s.mistakesCount == 1)
}

@Test func allWrongGivesZeroAccuracy() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s)); s.advance()
    s.select(wrongOption(in: s))
    #expect(s.accuracyPercent == 0 && s.mistakesCount == 2)
}

@Test func emptyQuizHasZeroAccuracy() {
    let s = QuizSession(words: [])
    #expect(s.accuracyPercent == 0 && s.mistakesCount == 0)
}
```

- [ ] **Step 2: Uruchom testy – mają nie przejść**

Run (gdzie jest toolchain): harness SwiftPM z `Lingo/DataModel/*.swift` + `LingoTests/QuizSessionTests.swift` (`swift test`) albo Xcode (⌘U) po dodaniu targetu testowego.
Expected: błąd kompilacji „value of type 'QuizSession' has no member 'mistakesCount'”.

- [ ] **Step 3: Zaimplementuj `mistakesCount` i `accuracyPercent`** w `Lingo/DataModel/QuizSession.swift` zgodnie z Interfaces; `mistakesCount += 1` w gałęzi błędnej odpowiedzi `select(_:)` (po guardzie `!isAnswered`). Komentarze dokumentacyjne po polsku, jak w reszcie pliku.

- [ ] **Step 4: Uruchom testy – mają przejść**

Expected: wszystkie testy w `QuizSessionTests` PASS (lub adnotacja o braku toolchaina).

- [ ] **Step 5: Commit**

```bash
git add -- Lingo/DataModel/QuizSession.swift LingoTests/QuizSessionTests.swift
git commit -m "feat: quiz session tracks mistakes and accuracy"
```

### Task 2: Ekran podsumowania w `QuizView`

**Files:**
- Modify: `Lingo/Views/QuizView.swift`

**Interfaces:**
- Consumes: `QuizSession.questions.count`, `QuizSession.accuracyPercent`, `QuizSession.mistakesCount` (Task 1).
- Produces: brak (zmiana tylko w widoku).

- [ ] **Step 1: Stan i przejście do podsumowania**
  - Dodaj `@State private var isQuizFinished = false`.
  - `body`: kolejność gałęzi `if isQuizFinished { summaryView } else if let question = session.currentQuestion { questionView(question) } else { emptyStateView }`.
  - Na `Group` dodaj `.navigationBarBackButtonHidden(isQuizFinished)` z komentarzem jak w `MatchingLessonView` (wyjście tylko przez „Zakończ lekcję”).
  - Przycisk „Zakończ quiz” na ostatnim pytaniu: zamiast `finishQuiz()` → `withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { isQuizFinished = true }`.

- [ ] **Step 2: `summaryView` i `statBox(title:value:)`** – skopiuj `MatchingLessonView.summaryView` i `statBox` (`Lingo/Views/MatchingLessonView.swift`, sekcja `// MARK: - Podwidoki`) do `QuizView` pod `// MARK: - Podsumowanie`, z różnicami:
  - ikona: `.foregroundStyle(Color.lingoSuccess)` zamiast lokalnego `successColor`;
  - kafelki: `statBox(title: "Pytania", value: "\(session.questions.count)")`, `statBox(title: "Skuteczność", value: "\(session.accuracyPercent)%")`, `statBox(title: "Pomyłki", value: "\(session.mistakesCount)")`;
  - przycisk „Zakończ lekcję” wywołuje istniejące `finishQuiz()` (bez argumentu – `onComplete` w quizie jest bezparametrowe).
  - Zaktualizuj komentarz przy `onComplete` (linia `/// Wywoływany po „Zakończ quiz” na ostatnim pytaniu.`) na „Wywoływany po „Zakończ lekcję” na podsumowaniu quizu.”.

- [ ] **Step 3: Sprawdzenie**

Run: build (CI na PR albo Xcode na Macu); w symulatorze: kategoria z lekcją quizu → odpowiedz na wszystkie pytania (część błędnie) → „Zakończ quiz”.
Expected: podsumowanie z poprawną liczbą pytań, skutecznością i pomyłkami; brak „Wstecz”; „Zakończ lekcję” wraca do listy, lekcja oznaczona jako ukończona, seria/cel dnia zaliczone raz. Bez Maca: zaznaczyć w raporcie „nieuruchomione”.

- [ ] **Step 4: Commit**

```bash
git add -- Lingo/Views/QuizView.swift
git commit -m "feat: quiz summary screen"
```
