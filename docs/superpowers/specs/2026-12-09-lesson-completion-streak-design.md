# Połączenie ukończenia lekcji ze streakiem – krótki projekt

## Cel i powód
Dziś działają dwa osobne systemy postępu. Dopasowanie zapisuje tylko „Ukończone” (`LessonProgressStore`), a fiszki i wideo liczą się tylko do celu dnia i serii (`ProgressManager`). Jedno ukończenie lekcji ma robić obie rzeczy, zgodnie z notatką w `Lingo/README.md`.

## Zakres
- Każdy ekran lekcji otwierany z listy (fiszki, wideo, dopasowanie) zgłasza ukończenie tylko przez callback `onComplete`.
- `ContentView` w `navigationDestination` zamienia `onComplete` na `progressStore.markCompleted(lesson)`.
- Hook `LessonProgressStore.onCompleted` jest podpięty raz, w `ContentView`, do `progressManager.completeLesson(wordsCount: lesson.words.count)`.
- Liczy się każde ukończenie, także powtórka lekcji (cel dnia mierzy dzienną naukę).

## Poza zakresem (non-goals)
- Quiz: zostaje przy bezpośrednim `ProgressManager.completeLesson`, bo nie ma lekcji (notatka w README przy „QuizView do DataModel i JSON”).
- Talia fiszek całej lekcji, logika „Nie znam”, zmiany w `ProgressManager`.

## Anti-goals
- Ekrany lekcji nie mogą znać `ProgressManager` ani `LessonProgressStore`.
- Jedno ukończenie nie może liczyć się dwa razy (np. callback i bezpośrednie wywołanie naraz).

## Podejścia
- **1. Callbacki z `ContentView` (wybrane):** jeden wzorzec dla wszystkich ekranów (jak dziś dopasowanie), jedno miejsce łączenia. Koszt: `onComplete` w trzech ekranach.
- 2. Ekrany wołają store z `@Environment`: odrzucone, bo fiszki musiałyby dostać lekcję, każdy ekran zależałby od store'a i byłyby dwa wzorce.
- 3. Store trzyma `ProgressManager`: odrzucone, bo wiąże listę ze streakiem.

## Decyzje
- `FlashcardsView` i `VideoLessonView` dostają `var onComplete: (() -> Void)? = nil` w miejsce `@EnvironmentObject progressManager`.
- Blokada w ekranie: `@State private var hasReportedCompletion = false` (zamiast obecnego `isCompleted`) z komentarzem „chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta”. Nie odróżnia powtórki od pierwszego razu – to, że lekcja była kiedyś ukończona, pamięta tylko `LessonProgressStore` (do „Ukończone”).
- `MatchingLessonView` zachowuje `onComplete: ((Int) -> Void)?` i dostaje tę samą blokadę w przycisku „Zakończ lekcję”, żeby wszystkie trzy ekrany działały tak samo.
- Liczba słówek do `completeLesson` to zawsze `lesson.words.count` (fiszki dziś dodają 1; moja decyzja).
- Logika łączenia (hook → licznik) testowana w `LessonProgressStore` (harness na Windowsie); `ProgressManager` (`@AppStorage`) i widoki sprawdza build w CI.
- README: notatka o streaku zaktualizowana po połączeniu; notatka o quizie przy „QuizView do DataModel i JSON”.

## Zostawione na później
- Przejście quizu na `markCompleted`, gdy dostanie dane z JSON.
