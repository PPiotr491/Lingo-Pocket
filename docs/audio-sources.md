# Źródła dźwięków

## Wymowa słówek – `Lingo/Media/Words`
- Wygenerowana modelem [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) (wagi na licencji Apache 2.0), brytyjski głos `bf_emma`. To głos syntetyczny.
- Nowe słówka: `uv run Tools/generate-audio.py`, potem odsłuch.

## Dźwięki odpowiedzi – `Lingo/Media/Sounds`
Pobrane z [Pixabay](https://pixabay.com/sound-effects/) na [Pixabay Content License](https://pixabay.com/service/license-summary/). Autora nie trzeba podawać, ale samych plików nie wolno rozpowszechniać osobno.

| Plik | Oryginał | Zmiany |
|---|---|---|
| `correct.m4a` | „Correct Choice”, freesound_community, nr 43861 | wycięty szum na końcu, wyrównana głośność |
| `incorrect.m4a` | „Error Notification 08”, Universfield, nr 206492 | wycięta cisza na początku, ściszony |
