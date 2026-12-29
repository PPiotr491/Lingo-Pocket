# Wymowa słówek i dźwięki odpowiedzi – projekt

## Cel
Przycisk ▶ na fiszce czyta słówko brytyjskim głosem, a odpowiedź w quizie i dopasowaniu ma dźwięk: inny dla dobrej, inny dla błędnej. Dotyczy punktu README „Pliki audio do flashcardów”. Kod odtwarzania już jest, brakuje plików.

## Zakres
- Cele: nagrania 52 słówek z `data.json`, dźwięki `correct` i `incorrect`, działający przełącznik „Efekty dźwiękowe”, skrypt do dogrania nowych słówek.
- Poza zakresem: przycisk wymowy w lekcjach z dopasowaniem i filmem, nowe słówka, nagrania zdań.
- Anty-cel: dźwięk przy wyciszonym iPhonie.

## Podejścia
1. **Kokoro, głos `bf_emma`** (wybrane przez użytkownika) – jeden brytyjski głos dla wszystkich słówek, model na licencji Apache 2.0, działa na komputerze.
2. **Lingua Libre / Wikimedia Commons** – prawdziwi ludzie, ale różne głosy i obowiązek podania autorów (CC BY-SA). Odrzucone.
3. **Głos wbudowany w iOS** – bez plików, ale brzmienie zależy od telefonu. Odrzucone.

## Projekt
- **Nagrania:** `Lingo/Media/Words/<audioName>.m4a`, mono, AAC. Słowo jest generowane w zdaniu i wycinane, bo Kokoro słabo czyta pojedyncze słowa. Tempo 0,9, a po odsłuchu użytkownika: „key” 1,0 i „bus stop” 0,8 (szybsze brzmi jak „bust up”).
- **Dźwięki odpowiedzi:** `Lingo/Media/Sounds/correct.m4a` i `incorrect.m4a` z Pixabay, przycięte. `incorrect` jest cichszy, żeby nie zniechęcał. Nazwa `ding` znika z kodu.
- **Wyciszony iPhone:** wymowa i dźwięki odpowiedzi milczą. Kategoria `.ambient` to zapewnia i nie przerywa muzyki z innych aplikacji (domyślna `.soloAmbient` by ją zatrzymała). Film zachowuje domyślną kategorię.
- **„Efekty dźwiękowe”:** przełącznik steruje oboma dźwiękami odpowiedzi (domyślnie włączony). Nie wpływa na wymowę.
- **Odtwarzanie:** jeden `SoundPlayer` zamiast trzech kopii w fiszkach, quizie i dopasowaniu.
