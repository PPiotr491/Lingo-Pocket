"""Sprawdza data.json bez Swifta: słówka lekcji i unikalność id.

Użycie: python -I Tools/check-data.py Lingo/DataModel/data.json
"""
import json
import sys

WORD_FIELDS = {"id", "englishTerm", "transcription", "translation", "imageName", "audioName"}

categories = json.load(open(sys.argv[1], encoding="utf-8"))
lessons = {lesson["id"]: lesson for category in categories for lesson in category["lessons"]}

breakfast = lessons["les_1"]["words"]
assert [w["englishTerm"] for w in breakfast] == ["apple", "bread", "cheese", "banana", "tomato"], "les_1: słówka"
assert [w["imageName"] for w in breakfast] == [
    "word-apple", "quiz-bread", "quiz-cheese", "quiz-banana", "quiz-tomato"], "les_1: obrazki"

cafe = lessons["les_2"]["words"]
assert [w["id"] for w in cafe] == ["word_10", "word_11", "word_12", "word_13", "word_14"], "les_2: id"
assert [w["englishTerm"] for w in cafe] == ["coffee", "milk", "please", "thank you", "how much"], "les_2: słówka"
assert [w["translation"] for w in cafe] == ["kawa", "mleko", "proszę", "dziękuję", "ile"], "les_2: tłumaczenia"
assert [w["audioName"] for w in cafe] == ["coffee", "milk", "please", "thank_you", "how_much"], "les_2: audio"
assert all(w["imageName"] == "word-apple" for w in cafe), "les_2: obrazki"

all_words = [w for lesson in lessons.values() for w in lesson["words"]]
assert all(set(w) == WORD_FIELDS for w in all_words), "pola słówek"
word_ids = [w["id"] for w in all_words]
assert len(set(word_ids)) == len(word_ids), "powtórzone id słówek"

quiz_ids = [w["id"] for lesson in lessons.values() for w in lesson.get("quiz", {}).get("words", [])]
assert len(set(quiz_ids)) == len(quiz_ids), "powtórzone id słów quizu"

print("DATA OK")
