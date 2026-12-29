"""Sprawdza data.json bez Swifta: słówka lekcji, unikalność id, obrazki i nagrania.

Użycie: python -I Tools/check-data.py Lingo/DataModel/data.json
"""
import json
import sys
from pathlib import Path

WORD_FIELDS = {"id", "englishTerm", "transcription", "translation", "imageName", "audioName"}

# Słówka bez własnego zdjęcia (apka ich nie pokazuje); używają zastępczego word-apple.
NO_PHOTO = {"please", "thank you", "how much", "potato", "onion", "strawberry", "lift"}

categories = json.load(open(sys.argv[1], encoding="utf-8"))
lessons = {lesson["id"]: lesson for category in categories for lesson in category["lessons"]}

cafe = lessons["les_2"]["words"]
assert [w["id"] for w in cafe] == ["word_10", "word_11", "word_12", "word_13", "word_14"], "les_2: id"
assert [w["englishTerm"] for w in cafe] == ["coffee", "milk", "please", "thank you", "how much"], "les_2: słówka"
assert [w["translation"] for w in cafe] == ["kawa", "mleko", "proszę", "dziękuję", "ile"], "les_2: tłumaczenia"
assert [w["audioName"] for w in cafe] == ["coffee", "milk", "please", "thank_you", "how_much"], "les_2: audio"

all_words = [w for lesson in lessons.values() for w in lesson["words"]]
assert all(set(w) == WORD_FIELDS for w in all_words), "pola słówek"
word_ids = [w["id"] for w in all_words]
assert len(set(word_ids)) == len(word_ids), "powtórzone id słówek"

quiz_ids = [w["id"] for lesson in lessons.values() for w in lesson.get("quiz", {}).get("words", [])]
assert len(set(quiz_ids)) == len(quiz_ids), "powtórzone id słów quizu"

placeholder = [w["englishTerm"] for w in all_words if w["imageName"] == "word-apple"]
assert set(placeholder) - {"apple"} <= NO_PHOTO, f"słówka z obrazkiem jabłka: {sorted(set(placeholder) - {'apple'} - NO_PHOTO)}"

word_images = {w["englishTerm"]: w["imageName"] for w in all_words}
for lesson in lessons.values():
    quiz_words = lesson.get("quiz", {}).get("words", [])
    images = [w["imageName"] for w in quiz_words]
    assert len(set(images)) == len(images), f"{lesson['id']}: powtórzone obrazki w quizie"
    for w in quiz_words:
        expected = word_images.get(w["word"], w["imageName"])
        assert w["imageName"] == expected, f"{lesson['id']}: {w['word']} ma inny obrazek niż fiszka ({expected})"

# Nagranie słówka ma nazwę z audioName; bez pliku przycisk wymowy po cichu nie działa.
media = Path(sys.argv[1]).resolve().parent.parent / "Media"
audio_names = {w["audioName"] for w in all_words}
recordings = {f.stem for f in (media / "Words").glob("*.m4a")}
assert audio_names <= recordings, f"słówka bez nagrania: {sorted(audio_names - recordings)}"
assert recordings <= audio_names, f"nagrania bez słówka: {sorted(recordings - audio_names)}"
missing_sounds = [name for name in ("correct", "incorrect") if not (media / "Sounds" / f"{name}.m4a").is_file()]
assert not missing_sounds, f"brak dźwięków: {missing_sounds}"

print("DATA OK")
