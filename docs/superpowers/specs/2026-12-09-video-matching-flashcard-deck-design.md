# Dopasowanie po filmie i talia fiszek z podsumowaniem – projekt

## Cel i powód
Dwie lekcje kończą się dziś za wcześnie albo bez ćwiczenia:
- Wideo „W kawiarni” kończy się samym przyciskiem „Zakończ lekcję” – słówka z filmu nie są ćwiczone.
- Fiszki pokazują tylko pierwsze słówko lekcji, a „Znam” od razu kończy lekcję; „Nie znam” nic nie robi.

Użytkownik chce: po filmie dopasowanie słów z filmu (jako krok tej samej lekcji), a w fiszkach całą talię kilku słówek, w której „Nie znam” liczy się do statystyk i karta wraca, lekcja kończy się dopiero, gdy wszystkie karty są „znane”, a na końcu jest ekran podsumowania. Podsumowanie ma używać kodu, który już jest w lekcji Dopasowania.

## Cele
1. Lekcja wideo ze słówkami: przycisk „Przejdź do lekcji” (nazwa od użytkownika) otwiera dopasowanie słów tej lekcji; ukończenie liczy się raz, po dopasowaniu.
2. Fiszki: talia wszystkich słówek lekcji, „Znam” odkłada kartę, „Nie znam” dolicza się do statystyk i wkłada kartę z powrotem do talii; po ostatniej „znanej” karcie – podsumowanie.
3. Wspólny ekran podsumowania wydzielony z `MatchingLessonView`, używany przez dopasowanie (także po filmie) i fiszki.
4. Dane: słówka z filmu w `les_2`, kilka słówek w „Śniadaniu” (`les_1`).

## Non-goals
- Pliki audio słówek (osobny punkt README; przycisk audio dalej szuka `audioName.m4a`).
- Podsumowanie w quizie i statystyki zbierane między lekcjami („Zbieranie statystyk”).
- Fiszki ze zdaniami, losowanie kolejności fiszek, zmiana wyglądu karty.
- Osobna lekcja dopasowania na liście (odrzucone przez użytkownika – wariant B).

## Anti-goals
- Lekcja wideo nie może liczyć się dwa razy (raz za film, raz za dopasowanie).
- Ekrany lekcji dalej nie znają `ProgressManager` ani `LessonProgressStore` (tylko `onComplete` / `onContinue`).
- Podsumowanie nie może się rozjechać między dopasowaniem a fiszkami (jeden widok).
- Fiszki nie mogą się zakończyć, póki jakaś karta jest „nieznana”.

## Ograniczenia
- Swift 5, `SWIFT_DEFAULT_ACTOR_ISOLATION = MainActor`, build w CI na iOS 26; na Windows brak Swift (testy `LingoTests` uruchamia się na maszynie z toolchainem).
- Obrazki słówek: jest tylko `word-apple` i `quiz-bread/cheese/banana/tomato`.
- Branch `video-matching-flashcards` wychodzi z `main` po merge'u PR #13 (quiz) i #14 (profil): `AppRoute` ma już `case quiz(Lesson)` i `case profile(username:)`, `route(for:)` zwraca trasę nieopcjonalnie, `data.json` ma lekcję `les_6` (quiz, id słów `qw_*`). Nowe id słówek `word_10`–`word_18` nie kolidują z istniejącymi.

## Podejścia
Dopasowanie po filmie – czym jest (decyzja użytkownika):
- **A. Krok tej samej lekcji (wybrane).**
- B. Osobna lekcja „W kawiarni – słówka” na liście: odrzucone.

Przejście z filmu do dopasowania:
- **1. Dopasowanie zastępuje film na stosie nawigacji (wybrane – rekomendacja, użytkownik nie zgłosił sprzeciwu):** `ContentView` podmienia ostatnią trasę `.video(lesson)` na `.matching(lesson)`. „Wstecz” i „Zakończ lekcję” w dopasowaniu wracają do listy. Koszt: ponowne obejrzenie filmu wymaga ponownego wejścia w lekcję.
- 2. Dopasowanie nad filmem: „wstecz” wraca do filmu, ale po „Zakończ lekcję” trzeba zdjąć dwa ekrany naraz (dopasowanie samo robi `dismiss`) – kruche; odrzucone.
- 3. Dopasowanie wbudowane w `VideoLessonView`: łączy dwa niezależne ekrany; odrzucone.

Logika talii fiszek:
- **Czysta struktura `FlashcardDeck` (wybrane):** testowalna bez SwiftUI, jak `QuizSession` (`Lingo/DataModel/QuizSession.swift`).
- Stan w widoku: nietestowalny na Windows/CI; odrzucone.

## Decyzje

### Dane (`data.json`)
- `les_2` „W kawiarni” – `words` (słowa z napisów filmu), `imageName: "word-apple"` (dopasowanie nie pokazuje obrazków), `audioName` = termin z `_` zamiast spacji (moja decyzja):
  - `word_10` coffee /ˈkɒf.i/ – kawa
  - `word_11` milk /mɪlk/ – mleko
  - `word_12` please /pliːz/ – proszę
  - `word_13` thank you /ˈθæŋk juː/ – dziękuję
  - `word_14` how much /haʊ ˈmʌtʃ/ – ile
- `les_1` „Śniadanie” – zostaje `word_1` apple, dochodzą (obrazki `quiz-*`, moja decyzja):
  - `word_15` bread /bred/ – chleb – `quiz-bread`
  - `word_16` cheese /tʃiːz/ – ser – `quiz-cheese`
  - `word_17` banana /bəˈnɑː.nə/ – banan – `quiz-banana`
  - `word_18` tomato /təˈmɑː.təʊ/ – pomidor – `quiz-tomato`
- Skutek: „W kawiarni” na liście pokazuje „5 słówek · 6 min · Wideo”, ukończenie dolicza 5 słówek; „Śniadanie” – 5 słówek.

### Wspólne podsumowanie – `Lingo/Views/LessonSummaryView.swift`
- `struct LessonStat: Identifiable, Equatable { let title: String; let value: String; var id: String { title } }`
- `struct LessonSummaryView: View { let lessonTitle: String; let stats: [LessonStat]; let onFinish: () -> Void }`
- Wygląd i teksty przeniesione 1:1 z `MatchingLessonView.summaryView` / `statBox`: ikona `checkmark.seal.fill` (kolor `lingoSuccess`), „Świetna robota!”, „Ukończyłeś lekcję „…””, kafelki statystyk, przycisk „Zakończ lekcję” (`PrimaryButtonStyle`) → `onFinish`.
- `MatchingLessonView` używa go ze statystykami „Słówka”, „Skuteczność”, „Pomyłki” (bez zmian wartości); blokada `hasReportedCompletion`, `onComplete` i `dismiss` zostają w `MatchingLessonView` (w `onFinish`).

### Fiszki
- `Lingo/DataModel/FlashcardDeck.swift`:
  ```swift
  struct FlashcardDeck: Equatable {
      init(words: [Word])
      let totalCount: Int
      private(set) var queue: [Word]            // kolejność z JSON-a
      private(set) var knownCount: Int
      private(set) var unknownTaps: Int         // każde „Nie znam”
      private(set) var repeatedWordIDs: Set<String>
      var currentWord: Word? { get }            // queue.first
      var isFinished: Bool { get }              // totalCount > 0 && queue.isEmpty
      var knownFirstTimeCount: Int { get }      // totalCount - repeatedWordIDs.count
      var progressText: String { get }          // "Znasz 2 z 5"
      var progressValue: Double { get }         // knownCount / totalCount; 0 przy pustej
      mutating func markKnown()                 // usuwa bieżącą kartę
      mutating func markUnknown()               // przenosi bieżącą na koniec, unknownTaps += 1, zapamiętuje id
  }
  ```
  Ostatnia karta + „Nie znam” → ta sama karta wraca od razu (kolejka z jednym elementem).
- `FlashcardsView(lesson: Lesson, onComplete: (() -> Void)? = nil)` zamiast `currentWord:`; talia w `@State`, tworzona raz na wizytę.
- Nagłówek: `lesson.title` i `deck.progressText` + pasek `deck.progressValue` (zamiast stałych „Fiszki: Jedzenie” / „38%”).
- Przy każdej nowej karcie karta wraca na przód (`isFlipped = false`); audio gra `currentWord.audioName`.
- Po `isFinished` – `LessonSummaryView` ze statystykami (moja decyzja co do nazw): „Słówka” = `totalCount`, „Od razu” = `knownFirstTimeCount`, „Nie znam” = `unknownTaps`; „Zakończ lekcję” → `onComplete` (blokada `hasReportedCompletion`) i `dismiss`. Na podsumowaniu ukryty przycisk „wstecz” (jak w dopasowaniu).
- Wyjście „wstecz” w trakcie talii nie zgłasza ukończenia.
- Lekcja fiszek bez słówek: komunikat „Ta lekcja nie ma jeszcze słówek” zostaje w `ContentView` (warunek `lesson.words.isEmpty` zamiast `if let word = lesson.words.first`).

### Wideo → dopasowanie
- `VideoLessonView` dostaje `onContinue: (() -> Void)? = nil` (w `init`). Gdy lekcja ma słówka i `onContinue` jest ustawione: przycisk „Przejdź do lekcji” → `onContinue()` (bez `onComplete`, bez `dismiss`). W przeciwnym razie – dzisiejszy „Zakończ lekcję”.
- `AppRoute.nextStep(after lesson: Lesson) -> AppRoute?`: `.matching(lesson)` dla lekcji wideo ze słówkami, inaczej `nil` – czysta funkcja do testów.
- `ContentView`, case `.video`: `onContinue` ustawione tylko, gdy `AppRoute.nextStep(after:)` nie jest nil; podmienia ostatni element `path` na tę trasę, tylko gdy ostatni element to wciąż `.video(lesson)` (podwójny tap nie robi nic drugi raz; moja decyzja). `onComplete` jak dziś (`markCompleted`) – używany tylko dla filmu bez słówek.
- Dopasowanie po filmie to zwykły `MatchingLessonView(lesson:)` – tytuł „W kawiarni”, jego `onComplete` → `markCompleted(lesson)` (jedno ukończenie lekcji, 5 słówek).
- Film zatrzymuje się przy podmianie ekranu przez istniejące `onDisappear(perform: pausePlayback)`.

### Testy
- `LingoTests/FlashcardDeckTests.swift`: start (pierwsza karta, „Znasz 0 z N”), „Znam” usuwa kartę, „Nie znam” przenosi na koniec i liczy, ta sama karta „Nie znam” dwa razy → `unknownTaps == 2`, `repeatedWordIDs.count == 1`, koniec dopiero po wszystkich „Znam”, ostatnia karta + „Nie znam” wraca, pusta talia nie jest `isFinished`, `knownFirstTimeCount`.
- `LingoTests/RouteMappingTests.swift`: `nextStep(after:)` – wideo ze słówkami → `.matching`, wideo bez słówek → nil, inne typy → nil.
- JSON: skrypt Python (pola i liczba słówek `les_1`, `les_2`, unikalne `id` słówek w całym pliku).
- Widoki: build w CI; na symulatorze – przejście film → dopasowanie → lista, cel dnia +1 raz; fiszki z „Nie znam” do końca i podsumowanie.

## Zostawione builderowi
- Układ nagłówka fiszek i paska postępu (w stylu nagłówka dopasowania), animacja zmiany karty, odstępy.
- Czy przenieść kolory fiszek (`.blue`, `Color.white`) na `Theme` – tylko jeśli dotyka i tak zmienianej linii.
