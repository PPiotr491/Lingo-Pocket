TODO:
Wiecej danych JSON do lekcji
Osiągnięcia
*Notatka:* przy dodawaniu osiągnięć trzeba zaktualizować Profil – sekcja „Odznaki” w `ProfileView` ma na razie przykładowe dane z makiety (`ProfileSampleData`).
Więcej assetów
**QuizView do DataModel i JSON**
*Notatka:* quiz nie dodaje nauczonych słów – pula słów jest w sekcji `quiz`, a `words` lekcji quizu zostaje puste, więc ukończenie dolicza 0 do „nauczonych słówek” (liczy się tylko do celu dnia).
Dopracowanie quizów (10 pytań w jednym quizie i dodane przejścia)
Pliki audio do flashcardów
**Ekran ustawień**
Zbieranie statystyk
*Notatka:* przy dodawaniu statystyk trzeba zaktualizować Profil – wykres „Ostatnie 7 dni” w `ProfileView` ma na razie przykładowe dane z makiety (`ProfileSampleData`).
Pozbyć się hardcodowanych danych(flashcards, profil, statystyki, )
Wybieranie 'celu na dziś' na starcie aplikacji i w ustawieniach (streak zwiększa się po zrobieniu celu)
*Notatka:* ukończenie lekcji z listy idzie przez `onComplete` → `LessonProgressStore.markCompleted` → `ProgressManager.completeLesson` (podpięte w `ContentView`); powtórka lekcji też liczy się do celu dnia.
W podsumowaniu fiszek zrobić scrollbox na 'Słówka w tej lekcji'
Usunąć wybór dziennego celu z menu głównego (zostawić tylko w ustawieniach)
zmiana podsumowania do filmu (liczyć slow, błędy, procent bledow
***Daily streak***
***Polączenia wszystkich przycisków (chyba częsciowo zrobione)***
***Profil***
***Statystyki na koniec lekcji***
***Lekcja z dopasowaniem znaczeń***
***Ekran z listą lekcji (Kaźdy typ lekcji osobno)***
***w homeView zmienić 'dzisiejsza lekcja' na 'cel na dziś'***
***Podsumowanie lekcji na koniec każdego typu lekcji (nie ma w fiszkach i filmie)***




Ewentualne:
logowanie się
3 ekrany na onboardingView
Fiszki z całymi zdaniami (fiszki bez obrazów)

**zadanie** - oznacza że punkt z listy został wykonany
***zadanie*** - oznacza że punkt z listy został wykonany i zweryfikowany jako działający
