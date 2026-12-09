TODO:
***Lekcja z dopasowaniem znaczeń***
***Ekran z listą lekcji (Kaźdy typ lekcji osobno)***
Statystyki na koniec lekcji
Profil
Wieciej danych JSON do lekcji
Daily streak
Osiągnięcia
Polączenia wszystkich przycisków
Więcej assetów
**QuizView do DataModel i JSON**
*Notatka:* quiz nie dodaje nauczonych słów – pula słów jest w sekcji `quiz`, a `words` lekcji quizu zostaje puste, więc ukończenie dolicza 0 do „nauczonych słówek” (liczy się tylko do celu dnia).
Dopracowanie quizów (10 pytań w jednym quizie i dodane przejścia)
Pliki audio do flashcardów
Animacje
Fiszki z całymi zdaniami (fiszki bez obrazów)
Ekran ustawień
Zbieranie statystyk
Pozbyć się hardcodowanych danych
***w homeView zmienić 'dzisiejsza lekcja' na 'cel na dziś'***
Wybieranie 'celu na dziś' na starcie aplikacji i w ustawieniach (streak zwiększa się po zrobieniu celu)
*Notatka:* ukończenie lekcji z listy idzie przez `onComplete` → `LessonProgressStore.markCompleted` → `ProgressManager.completeLesson` (podpięte w `ContentView`); powtórka lekcji też liczy się do celu dnia.
Podsumowanie lekcji na koniec każdego typu lekcji (nie ma w fiszkach i filmie)


Ewentualne logowanie się
3 ekrany na onboardingView

**zadanie** - oznacza że punkt z listy został wykonany
***zadanie*** - oznacza że punkt z listy został wykonany i zweryfikowany jako działający
