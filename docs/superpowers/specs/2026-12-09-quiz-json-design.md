# QuizView z danych JSON i quiz na liście lekcji – krótki projekt

## Cel i powód
`QuizView` ma na sztywno wpisane jedno pytanie („cheese”), liczniki („Pytanie 4 z 10”) i tytuł, nie jest nigdzie podpięty i zapisuje postęp bezpośrednio przez `ProgressManager`. Punkt z `Lingo/README.md` „QuizView do DataModel i JSON”: quiz bierze słowa z `data.json`, pojawia się na liście lekcji jako osobna lekcja i zgłasza ukończenie tak jak pozostałe lekcje (`onComplete` → `LessonProgressStore.markCompleted`).

## Zakres
- Nowa opcjonalna sekcja `quiz` w lekcji (jak `video`) z pulą słów: id, słowo, tłumaczenie, obrazek.
- Pytania losowane z puli przy każdym otwarciu quizu: każde słowo jest raz poprawną odpowiedzią, do niego dolosowane 3 inne słowa z puli (razem 4 obrazki, jeden poprawny); kolejność pytań i obrazków losowa.
- Nowa lekcja `les_6` „Quiz: Jedzenie” w kategorii „Jedzenie”.
- Trasa `AppRoute.quiz(lesson)`; wiersz quizu na liście otwiera `QuizView`.
- `QuizView(lesson:onComplete:)` przechodzi przez wszystkie wylosowane pytania, z prawdziwymi licznikami.

## Poza zakresem (non-goals)
- 10 pytań w quizie i animowane przejścia między pytaniami (punkt „Dopracowanie quizów”).
- Ekran podsumowania na koniec quizu.
- Przeniesienie kolorów `QuizView` (`Color(hex:)`) na `Theme`.
- Plik dźwiękowy `ding.m4a` (nadal go brak; kod odtwarzania zostaje).

## Anti-goals
- `QuizView` nie zna `ProgressManager` ani `LessonProgressStore`.
- Jedno ukończenie quizu nie liczy się dwa razy.
- Pytania nie mogą zostać w kodzie widoku.
- Kolejność nie może się przetasować w trakcie jednej wizyty (np. przy odświeżeniu widoku).

## Podejścia
- 1. Pytania generowane z `words` lekcji: bez nowego modelu, ale `Word` wymaga transkrypcji i audio, których quiz nie używa.
- 2. Sekcja `quiz` z gotowymi pytaniami i opcjami (`isCorrect`) w stałej kolejności: pierwotnie zatwierdzone, potem zmienione przez użytkownika – za dużo powtórzeń w JSON-ie, brak losowości.
- **3. Sekcja `quiz` z pulą słów, pytania losowane w aplikacji (wybrane przez użytkownika):** JSON podaje tylko id, słowo, tłumaczenie i obrazek; aplikacja losuje kolejność pytań i 4 obrazki do każdego.

## Decyzje
- Format danych (decyzja użytkownika co do pól):
  ```json
  "quiz": { "words": [
    { "id": "qw_1", "word": "bread", "translation": "chleb", "imageName": "quiz-bread" },
    { "id": "qw_2", "word": "cheese", "translation": "ser", "imageName": "quiz-cheese" }
  ] }
  ```
  Modele `QuizContent` (`words: [QuizWord]`) i `QuizWord` (Codable, Identifiable, Hashable) w `DataModels.swift`; `Lesson.quiz: QuizContent?`. Stary `QuizOption` z `QuizView.swift` znika.
- Pytanie (`QuizQuestion`: `answer` + `options`) to typ czasu działania, nie z JSON-a. Jedno pytanie na każde słowo puli; opcje = odpowiedź + do 3 innych losowych słów puli, przetasowane. Pula mniejsza niż 4 słowa → tyle opcji, ile słów (moja decyzja); pusta pula → komunikat „Ten quiz nie ma jeszcze pytań”.
- Losowanie raz na wizytę (stan widoku tworzony przy wejściu); powtórka quizu losuje od nowa.
- Lekcja `les_6`: „Quiz: Jedzenie”, A1, 3 min, `type: "quiz"`, `imageName: "quiz-cheese"`, `words: []`, pula 4 słów: bread/chleb, cheese/ser, banana/banan, tomato/pomidor z obrazkami `quiz-*` (tyle jest obrazków). (moja decyzja)
- `words` lekcji puste → ukończenie quizu dolicza 0 słówek; quiz sprawdza znane słówka, nie uczy nowych; wiersz listy: „3 min · Quiz”. (moja decyzja)
- `AppRoute.route(for:)` zwraca trasę dla każdego typu (nieopcjonalnie); w `LessonListView` znika gałąź wiersza bez nawigacji i `isNavigable`.
- `QuizView`: tytuł nawigacji = `lesson.title`; „Pytanie X z N”, „K poprawne” (odmiana: 1 poprawna, 2–4 poprawne, 0/5+ poprawnych), pasek = numer pytania / N; po odpowiedzi przycisk „Dalej”, po ostatnim pytaniu „Zakończ quiz” → `onComplete` i powrót. Blokada `@State private var hasReportedCompletion = false` jak w pozostałych ekranach.
- Testy: `RouteMappingTests` – quiz otwiera `.quiz(lesson)`; testy losowania (każde słowo raz odpowiedzią, opcje unikalne i zawierają odpowiedź, kolejność się zmienia); `Tools/ModelChecks` naprawione (dziś się nie kompiluje) i rozszerzone o dekodowanie puli oraz unikalność id słów.
- README: usunąć notatkę o bezpośrednim `ProgressManager.completeLesson` w quizie.

## Zostawione builderowi
- Sposób losowania (`shuffled()` / `randomElement`), drobny układ przycisku „Dalej”, nazwy pomocniczych funkcji.
