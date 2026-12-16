# Podsumowanie quizu – projekt

## Cel
Quiz kończy się ekranem podsumowania, tak jak fiszki, wideo i dopasowywanie. Dziś „Zakończ quiz” na ostatnim pytaniu od razu zapisuje ukończenie i zamyka ekran (`QuizView.finishQuiz()`).

## Zakres
- Cele: ekran podsumowania w `QuizView` po ostatnim pytaniu, ze statystykami wyniku.
- Poza zakresem: wspólny komponent podsumowania dla wszystkich lekcji, lista błędnych słówek, powtórka quizu.
- Anty-cel: ukończenie lekcji nie może się zgubić (wyjście z podsumowania bez zapisu).

## Podejścia
1. **Wspólny komponent podsumowania** dla czterech lekcji – odrzucone przez zespół: podsumowania mają pozostać różne.
2. **Kopia podsumowania z dopasowywania (`MatchingLessonView.summaryView` + `statBox`) w `QuizView`** – wybrane przez użytkownika.

## Projekt
- `QuizView` dostaje `@State isQuizFinished`. Na ostatnim pytaniu przycisk nadal brzmi „Zakończ quiz”, ale ustawia `isQuizFinished = true` (animacja sprężyny jak w dopasowywaniu) zamiast zamykać ekran.
- Podsumowanie jest kopią układu z dopasowywania: ikona `checkmark.seal.fill`, „Świetna robota!”, „Ukończyłeś lekcję „<tytuł>””, rząd trzech kafelków, przycisk „Zakończ lekcję” (`PrimaryButtonStyle`).
- Kafelki: „Pytania” (liczba pytań), „Skuteczność” (procent), „Pomyłki”.
- „Zakończ lekcję” robi to, co dziś `finishQuiz()`: jednorazowo `onComplete`, potem `dismiss()`.
- Na podsumowaniu przycisk „Wstecz” jest ukryty (`navigationBarBackButtonHidden`), jak w dopasowywaniu.
- Logika wyniku w `QuizSession` (z testami w `QuizSessionTests`):
  - `mistakesCount` – liczba błędnych odpowiedzi, zliczana w `select(_:)` obok `correctCount`. Po ostatnim pytaniu `correctCount + mistakesCount == questions.count`.
  - `accuracyPercent = round(correctCount / questions.count * 100)`, 0 przy pustym quizie.

## Decyzje Claude'a (zaakceptowane przez użytkownika)
- Etykieta „Pytania” zamiast „Słówka” – quiz mówi o pytaniach („Pytanie 2 z 4”).
- Skuteczność liczona względem liczby pytań (jedna próba na pytanie), a nie jak w dopasowywaniu.
- Kolor ikony: `Color.lingoSuccess` (ten sam odcień co lokalne `successColor` w dopasowywaniu).
- Tło ekranu quizu bez zmian.

## Dla wykonawcy
- Projektu nie da się zbudować na Windowsie – weryfikacja w Xcode/symulatorze na Macu.
