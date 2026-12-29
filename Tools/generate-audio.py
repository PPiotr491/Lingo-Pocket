# /// script
# requires-python = ">=3.10,<3.13"
# dependencies = [
#   "kokoro==0.9.4",
#   "torch==2.8.0",
#   "soundfile",
#   "en-core-web-sm @ https://github.com/explosion/spacy-models/releases/download/en_core_web_sm-3.8.0/en_core_web_sm-3.8.0-py3-none-any.whl",
# ]
# ///
"""Nagrywa wymowę słówek z data.json głosem Kokoro do Lingo/Media/Words (wymaga uv i ffmpeg).

Użycie:
  uv run Tools/generate-audio.py            tylko brakujące nagrania
  uv run Tools/generate-audio.py key soup   podane słówka od nowa (audioName)

Nowe nagrania trzeba odsłuchać: Kokoro miewa problemy z krótkimi słowami.
"""
import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
WORDS_DIR = ROOT / "Lingo" / "Media" / "Words"

VOICE = "bf_emma"
# Pojedyncze słowo Kokoro czyta słabo, więc słówko kończy zdanie i jest z niego wycinane.
DEFAULT = ("Please listen, and repeat after me: {}.", 0.9)
# Słówka, które po odsłuchu wymagały innego zdania albo tempa.
OVERRIDES = {
    "key": ("Here is a new English word: {}.", 1.0),
    "bus_stop": ("Listen to the next word, and say it aloud: {}.", 0.8),
}

RATE = 24_000  # częstotliwość Kokoro
FRAME = 120  # 5 ms


def loudness(audio):
    """Głośność kolejnych ramek w dB względem najgłośniejszej."""
    import numpy as np

    count = len(audio) // FRAME
    frames = audio[: count * FRAME].reshape(count, FRAME)
    level = 20 * np.log10(np.sqrt((frames**2).mean(axis=1)) + 1e-9)
    return level - level.max()


def cut_word(audio, start_seconds):
    """Wycina słówko od pauzy najbliższej `start_seconds` do końca mowy."""
    speech = loudness(audio) > -42
    expected = int(start_seconds * RATE / FRAME)
    pauses, begin = [], None
    for i, is_speech in enumerate([*speech, True]):
        if not is_speech and begin is None:
            begin = i
        elif is_speech and begin is not None:
            pauses.append((begin, i))
            begin = None
    near = [p for p in pauses if p[1] > expected - 60 and p[0] < expected + 50]
    if not near:
        raise SystemExit("Brak pauzy przed słówkiem – spróbuj innego zdania w OVERRIDES.")
    pause = max(near, key=lambda p: p[1] - p[0])
    start = max(pause[0] + 2, pause[1] - 12)
    end = int(speech.nonzero()[0][-1]) + 17
    return audio[start * FRAME : end * FRAME].copy()


def finish(audio):
    """Łagodne brzegi, wspólna głośność i odrobina ciszy wokół słówka."""
    import numpy as np

    fade_in, fade_out = int(0.008 * RATE), int(0.05 * RATE)
    audio[:fade_in] *= np.linspace(0, 1, fade_in)
    audio[-fade_out:] *= np.linspace(1, 0, fade_out)
    level = loudness(audio)
    active = audio[: len(level) * FRAME].reshape(len(level), FRAME)[level > -30]
    audio *= 10 ** (-19 / 20) / np.sqrt((active**2).mean())
    audio *= min(1, 0.89 / np.abs(audio).max())
    return np.concatenate([np.zeros(int(0.04 * RATE)), audio, np.zeros(int(0.1 * RATE))])


def record(pipeline, name, term):
    import soundfile

    sentence, speed = OVERRIDES.get(name, DEFAULT)
    result = next(pipeline(sentence.format(term), voice=VOICE, speed=speed))
    words = [token for token in result.tokens if token.text != "."]
    first = words[-len(term.split())]
    audio = finish(cut_word(result.audio.numpy(), first.start_ts))
    with tempfile.TemporaryDirectory() as folder:
        wav = Path(folder) / "word.wav"
        soundfile.write(wav, audio, RATE)
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", wav, "-ar", "44100", "-ac", "1",
             "-c:a", "aac", "-b:a", "96k", "-movflags", "+faststart", WORDS_DIR / f"{name}.m4a"],
            check=True,
        )
    print(f"{name}.m4a")


def main():
    data = json.loads((ROOT / "Lingo/DataModel/data.json").read_text(encoding="utf-8"))
    terms = {
        word["audioName"]: word["englishTerm"]
        for category in data for lesson in category["lessons"] for word in lesson["words"]
    }
    names = sys.argv[1:] or [name for name in terms if not (WORDS_DIR / f"{name}.m4a").is_file()]
    unknown = [name for name in names if name not in terms]
    if unknown:
        raise SystemExit(f"Nie ma takich audioName w data.json: {unknown}")
    if not names:
        print("Wszystkie słówka mają nagrania.")
        return

    from kokoro import KPipeline

    WORDS_DIR.mkdir(parents=True, exist_ok=True)
    pipeline = KPipeline(lang_code="b", repo_id="hexgrad/Kokoro-82M", device="cpu")
    for name in names:
        record(pipeline, name, terms[name])


if __name__ == "__main__":
    main()
