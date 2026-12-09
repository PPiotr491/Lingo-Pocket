# Ekran 07 – Profil – krótki projekt

## Cel i powód
Punkt „Profil” z `Lingo/README.md`: ekran podsumowania postępów wg makiety (dokumentacja, rozdz. 5.7, rys. 9; Figma „Lingo Pocket – makieta”, ramka 07 – Profil): awatar i imię, trzy kafelki statystyk, wykres „Ostatnie 7 dni”, sekcja „Odznaki”.

## Zakres
- Nowa trasa `AppRoute.profile` i widok `ProfileView`.
- Wejście z HomeView: mały awatar `profile-avatar` po lewej od „Cześć, Ola!” (decyzja użytkownika).
- Kafelki z prawdziwymi danymi `ProgressManager`; wykres i odznaki z przykładowymi danymi z makiety (wariant A, decyzja użytkownika).
- README: notatki przy „Zbieranie statystyk” i „Osiągnięcia”, że trzeba wtedy zaktualizować Profil (decyzja użytkownika).

## Poza zakresem (non-goals)
- Ekran ustawień (zębatka widoczna, nieaktywna), zbieranie minut nauki, logika odznak, edycja imienia/awatara, Tab Bar z makiety.

## Anti-goals
- Przykładowe dane nie mogą być rozsiane po widoku – jedno miejsce (`ProfileSampleData`), żeby punkty „Zbieranie statystyk” i „Osiągnięcia” podmieniły tylko źródło.
- Profil nie zmienia `ProgressManager` (tylko czyta).

## Podejścia
- **1. Trasa w `NavigationStack` (wybrane):** `NavigationLink(value: AppRoute.profile)` jak kafelki kategorii; spójne z resztą nawigacji.
- 2. Arkusz (`sheet`): odrzucone – wyłamuje się z wzorca tras.
- 3. Tab Bar jak w makiecie: odrzucone – aplikacja nie ma paska zakładek; to osobna przebudowa.

## Decyzje
- HomeView: awatar w kółku ~44 pt na początku `header` (przed „Cześć, …”), etykieta VoiceOver „Profil”.
- Nagłówek profilu: awatar ~72 pt, imię = `username` z HomeView („Ola”, przekazane do `ProfileView`), „Poziom A1 · uczy się od 12 października” jako stały tekst w `ProfileSampleData`, zębatka nieaktywna. (moja decyzja)
- Kafelki: `currentStreak` → „N dni” / „Seria”, `totalWordsLearned` → liczba / „Słówka”, `totalLessonsCompleted` → liczba / „Lekcje”; „dzień/dni” przez `polishPlural` (1 dzień, 2 dni, 5 dni). (moja decyzja)
- Wykres: 7 słupków Pn–Nd z `ProfileSampleData`, nagłówek „52 min nauki” (suma minut); słupki rosną od 0 (0,6 s, ease-out, opóźnienie 0,05 s na słupek).
- Odznaki: „Zdobyte: 3 z 12”; Seria 7 dni (`badge-streak`), 100 słówek (`badge-words`), Mistrz quizu (`badge-quiz`), zablokowana „Seria 30 dni” (kłódka); pojawiają się ze sprężyną.
- Styl: `Theme` (`lingoSurface`, `lingoAccent`, `lingoTextPrimary/Secondary`, `lingoCardShadow()`), jak HomeView.
- Testy: trasa `.profile` (Hashable/równość), teksty kafelków i suma minut na czystej logice; wygląd – build w CI.
- README: „Profil” oznaczony jako wykonany po wdrożeniu.

## Zostawione builderowi
- Dokładne odstępy i rozmiary czcionek wg makiety, nazwy pomocniczych podwidoków.
