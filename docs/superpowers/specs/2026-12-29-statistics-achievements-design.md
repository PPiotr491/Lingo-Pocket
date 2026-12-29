# Statystyki i osiągnięcia – projekt

## Cel
Profil pokazuje prawdziwy postęp zamiast danych z makiety (`ProfileSampleData`), a odznaki zdobywa się głównie na podstawie zebranych statystyk. Dotyczy punktów README „Zbieranie statystyk” i „Osiągnięcia”.

## Zakres
- Cele: czas nauki na dzień, wyniki quizów i dopasowań, liczba różnych słówek, data startu, 12 odznak, pełny reset.
- Poza zakresem: komunikat „Nowa odznaka!” po lekcji, nowe grafiki, poziom inny niż stałe „Poziom A1”, usunięcie wyboru celu z ekranu głównego.
- Anty-cel: odznaka lub licznik, który da się nabić powtarzaniem jednej lekcji słówek; odznaka, która znika.

## Podejścia
1. **A. Tylko różne słówka (wybrane przez użytkownika)** – liczone z ukończonych lekcji i `data.json`. Uczciwe, ale przy 52 różnych słówkach w danych „100 słówek” jest nieosiągalne, więc progi to 10, 25 i 50.
2. **B. Słówka z powtórkami (jak dotąd)** – „100 słówek” osiągalne, ale wystarczy powtarzać jedną lekcję. Odrzucone.

## Projekt
- **Słówka** – różne `englishTerm` (bez wielkości liter) z ukończonych lekcji. Dotychczasowy licznik `totalWordsLearned` znika. Quizy nadal nie dodają słówek.
- **Czas** – liczony, gdy na wierzchu jest ekran lekcji i aplikacja jest aktywna; także lekcja przerwana, bez czasu w tle. Nauka przez północ dzieli się na dwa dni.
- **Wykres** – ostatnie 7 dni kończące się dziś, minuty zaokrąglone.
- **Podpis** – „Poziom A1 · uczy się od 12 października” od dnia pierwszej ukończonej lekcji po tej zmianie (inny rok: z rokiem); wcześniej samo „Poziom A1”.
- **Odznaki** (4 w rzędzie, wszystkie widoczne):

| Rząd | Odznaki |
|---|---|
| 1 | Seria 3 dni · Seria 7 dni · Seria 30 dni · Godzina nauki |
| 2 | 10 słówek · 25 słówek · 50 słówek · Cała kategoria |
| 3 | Pierwsza lekcja · 25 lekcji · Mistrz quizu (quiz na 100%) · Bez pomyłek (dopasowanie) |

- „25 lekcji” liczy też powtórki, tak jak kafelek „Lekcje” (w danych jest tylko 13 lekcji).
- Zdobyta odznaka jest zapisywana i zostaje na stałe. Niezdobyta: kłódka i nazwa.
- Obrazki: serie `badge-streak`, słówka `badge-words`, Mistrz quizu `badge-quiz`; reszta – ikona SF Symbol w kolorowym medalionie na białym kole.
- **Reset** w Ustawieniach czyści też ukończone lekcje, statystyki i odznaki.

## Dla wykonawcy
- Branch `statistics-achievements` wychodzi z `word-images` (PR #21), bo oba zmieniają sąsiednie linie README.
- Nie da się zbudować aplikacji na Windowsie: logikę sprawdza `swift test` w WSL, widoki – build w CI i symulator.
