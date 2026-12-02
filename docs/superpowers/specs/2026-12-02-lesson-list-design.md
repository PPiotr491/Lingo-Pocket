# Ekran listy lekcji (ekran 03) – krótki projekt

## Cel i powód
Zastąpić placeholder `LessonListView` ekranem 03 z makiety (`Lingo_Pocket_dokumentacja.pdf`, rozdz. 5.3). Użytkownik wybiera kategorię na `HomeView`, widzi jej lekcje i otwiera je jednym dotknięciem. To punkt „Ekran z listą lekcji" z `Lingo/README.md`.

## Zakres
- Nagłówek kategorii z przyciskiem „Wstecz" (systemowy).
- Filtry: Wszystkie / A1 / A2 (zawężają listę).
- Postęp kategorii: „Ukończono X z N lekcji" + procent + pasek. Liczy całą kategorię, niezależnie od filtra.
- Wiersz lekcji: miniatura, tytuł, „N słówek · M min", etykieta typu (Fiszki / Wideo / Dopasowanie), „Ukończone", szewron.
- Animacja: wiersze pojawiają się kaskadowo (opóźnienie 0,05 s, fade + przesunięcie 12 pt).
- Dotknięcie wiersza otwiera ekran właściwy dla typu lekcji.

## Poza zakresem (non-goals)
- Logika streaka i celu dnia (branch `streak`).
- Tab Bar.
- Quiz jako typ lekcji otwierany z listy (typ `quiz` jest w modelu, ekran zostaje na później).
- Przerabianie `FlashcardsView` na talię słówek lekcji (osobny krok, jeśli fiszki mają się otwierać z listy).

## Podejścia
- **A (wybrane):** mały `LessonProgressStore` trzyma id ukończonych lekcji w `UserDefaults`; lista tylko czyta; zapis tam, gdzie jest koniec lekcji (dziś dopasowanie). Hook `onCompleted` przygotowany pod streak, na razie nieużywany.
- B: najpierw merge `streak` i rozbudowa `ProgressManager`. Odrzucone: za duży zakres, dotyka 4 ekranów.
- C: bez stanu ukończenia. Odrzucone: odbiega od makiety.

## Decyzje
- `Lesson` dostaje `type` (`flashcards` | `video` | `matching` | `quiz`) i `imageName` (assety `lesson-*` już istnieją). Pola zapisane w `data.json`.
- Jedna lekcja ma jeden typ.
- Nowe `Route` w `ContentView`: `.flashcards(Lesson)`, `.video(Lesson)`, `.matching(Lesson)`; `HomeView` i `LessonListView` używają `NavigationLink(value:)`.
- Gałąź `origin/matching-lesson` jest zmergowana; jej tymczasowy przycisk w `LessonListView` znika.
- `LessonProgressStore`: `@Observable`, `completedIDs: Set<String>`, `markCompleted(_:)`, `isCompleted(_:)`, `var onCompleted: ((Lesson) -> Void)?`. Wstrzykiwany przez `.environment`.
- Styl: istniejące tokeny z `Theme.swift` (`lingoSurface`, `lingoCardShadow`, `lingoAccent` itd.), wzorzec kafelka jak `CategoryTile`.

## Zostawione na później (builder / merge ze streakiem)
- Czy powtórka ukończonej lekcji liczy się do celu dnia (zależy od `ProgressManager.completeLesson`, który zlicza każde wywołanie).
- Uzupełnienie `data.json` o więcej lekcji (w tym A2), żeby filtry miały co pokazać.
