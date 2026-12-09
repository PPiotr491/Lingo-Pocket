# QuizView z danych JSON i quiz na liście lekcji – krótki projekt

## Cel i powód
`QuizView` ma na sztywno wpisane jedno pytanie („cheese”), liczniki („Pytanie 4 z 10”) i tytuł, nie jest nigdzie podpięty i zapisuje postęp bezpośrednio przez `ProgressManager`. Punkt z `Lingo/README.md` „QuizView do DataModel i JSON”: quiz bierze pytania z `data.json`, pojawia się na liście lekcji jako osobna lekcja i zgłasza ukończenie tak jak pozostałe lekcje (`onComplete` → `LessonProgressStore.markCompleted`).

## Zakres
- Nowa opcjonalna sekcja `quiz` w lekcji (jak `video`), z listą pytań; każde pytanie ma własne opcje z obrazkami i dokładnie jedną poprawną.
- Nowa lekcja `les_6` „Quiz: Jedzenie” w kategorii „Jedzenie”.
- Trasa `AppRoute.quiz(lesson)`; wiersz quizu na liście otwiera `QuizView`.
- `QuizView(lesson:onComplete:)` przechodzi przez wszystkie pytania lekcji, z prawdziwymi licznikami.

## Poza zakresem (non-goals)
- 10 pytań w quizie i animowane przejścia między pytaniami (punkt „Dopracowanie quizów”).
- Ekran podsumowania na koniec quizu.
- Przeniesienie kolorów `QuizView` (`Color(hex:)`) na `Theme`.
- Plik dźwiękowy `ding.m4a` (nadal go brak; kod odtwarzania zostaje).

## Anti-goals
- `QuizView` nie zna `ProgressManager` ani `LessonProgressStore`.
- Jedno ukończenie quizu nie liczy się dwa razy.
- Pytania nie mogą zostać w kodzie widoku.

## Podejścia
- 1. Pytania generowane z `words` lekcji (błędne odpowiedzi = obrazki innych słówek): bez nowego modelu, ale wymaga ≥4 słówek z różnymi obrazkami i daje losowy układ.
- **2. Osobna sekcja `quiz` w JSON-ie (wybrane przez użytkownika):** pełna kontrola nad pytaniami i opcjami, kosztem dłuższego JSON-a.

## Decyzje
- Format danych:
  ```json
  "quiz": { "questions": [
    { "id": "q_1", "term": "cheese", "translation": "ser",
      "options": [
        { "id": "o_1", "word": "bread", "imageName": "quiz-bread", "isCorrect": false },
        { "id": "o_2", "word": "cheese", "imageName": "quiz-cheese", "isCorrect": true }
      ] }
  ] }
  ```
  Modele `QuizContent`, `QuizQuestion`, `QuizOption` w `DataModels.swift` (Codable, Hashable; pytanie i opcja Identifiable po `id` z JSON-a). `QuizOption` przenosi się z `QuizView.swift` do modelu.
- `Lesson.quiz: QuizContent?` – opcjonalne, inne lekcje go nie mają.
- Lekcja `les_6`: „Quiz: Jedzenie”, A1, 3 min, `type: "quiz"`, `imageName: "quiz-cheese"`, `words: []`, 4 pytania (bread, cheese, banana, tomato – tyle jest obrazków `quiz-*`). (moja decyzja)
- `words` puste → ukończenie quizu dolicza 0 słówek; quiz sprawdza znane słówka, nie uczy nowych. (moja decyzja)
- `AppRoute.route(for:)` zwraca trasę dla każdego typu (nieopcjonalnie); w `LessonListView` znika gałąź wiersza bez nawigacji i `isNavigable`.
- `QuizView`: tytuł nawigacji = `lesson.title`; „Pytanie X z N”, „K poprawne”, pasek postępu z bieżącego stanu; po odpowiedzi przycisk „Dalej”, po ostatnim pytaniu „Zakończ quiz” → `onComplete` i powrót. Blokada `@State private var hasReportedCompletion = false` jak w pozostałych ekranach. Lekcja bez pytań → komunikat „Ten quiz nie ma jeszcze pytań”.
- Testy: `RouteMappingTests` – quiz otwiera `.quiz(lesson)`; `Tools/ModelChecks` naprawione (dziś się nie kompiluje: brak `type`/`imageName`, stara liczba lekcji) i rozszerzone o dekodowanie quizu oraz sprawdzenie „dokładnie jedna poprawna opcja w każdym pytaniu”.
- README: usunąć notatkę o bezpośrednim `ProgressManager.completeLesson` w quizie.

## Zostawione builderowi
- Kolejność opcji w JSON-ie (bez losowania w widoku), drobny układ przycisku „Dalej”, nazwy pomocniczych funkcji.
