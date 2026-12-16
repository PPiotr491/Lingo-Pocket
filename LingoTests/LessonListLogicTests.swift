import Foundation
import Testing
@testable import Lingo

// Testy czystej logiki ekranu listy lekcji (bez SwiftUI).

private func word(_ id: String) -> Word {
    Word(id: id, englishTerm: id, transcription: "", translation: id, imageName: "word-apple", audioName: id)
}

private func lesson(
    _ id: String,
    level: String = "A1",
    minutes: Int = 5,
    words: Int = 0,
    type: LessonType = .flashcards
) -> Lesson {
    Lesson(
        id: id,
        title: id,
        level: level,
        durationMinutes: minutes,
        words: (0..<words).map { word("\(id)_w\($0)") },
        video: nil,
        type: type,
        imageName: "lesson-breakfast"
    )
}

private func category(_ lessons: [Lesson]) -> Lingo.Category {
    Lingo.Category(id: "cat", title: "Jedzenie", imageName: "category-food", lessons: lessons)
}

@Test func progressRoundsHalfUp() {
    let lessons = (0..<24).map { lesson("les_\($0)") }
    let completed: Set<String> = ["les_0", "les_1", "les_2"]

    let progress = category(lessons).progress(completedIDs: completed)

    #expect(progress.completed == 3)
    #expect(progress.total == 24)
    #expect(progress.percent == 13)
    #expect(progress.text == "Ukończono 3 z 24 lekcji")
}

@Test func progressEmptyCategory() {
    let progress = category([]).progress(completedIDs: ["les_1"])

    #expect(progress.completed == 0)
    #expect(progress.total == 0)
    #expect(progress.percent == 0)
    #expect(progress.text == "Ukończono 0 z 0 lekcji")
}

@Test func progressIgnoresStaleIDs() {
    let lessons = [lesson("les_1"), lesson("les_2")]
    let completed: Set<String> = ["les_1", "les_2", "removed_1", "removed_2"]

    let progress = category(lessons).progress(completedIDs: completed)

    #expect(progress.completed == 2)
    #expect(progress.percent == 100)
}

@Test func filterMatchesLevel() {
    let a1 = lesson("a1", level: "A1")
    let a2 = lesson("a2", level: "A2")

    #expect(LessonFilter.all.matches(a1))
    #expect(LessonFilter.all.matches(a2))
    #expect(LessonFilter.a1.matches(a1))
    #expect(!LessonFilter.a1.matches(a2))
    #expect(LessonFilter.a2.matches(a2))
    #expect(!LessonFilter.a2.matches(a1))
}

@Test func filterLabels() {
    #expect(LessonFilter.allCases.map(\.label) == ["Wszystkie", "A1", "A2"])
}

@Test func metaTextOmitsZeroWords() {
    #expect(lesson("v", minutes: 6, words: 0, type: .video).metaText == "6 min · Wideo")
    #expect(lesson("f", minutes: 5, words: 8, type: .flashcards).metaText == "8 słówek · 5 min · Fiszki")
}

@Test func lessonTypeLabels() {
    #expect(LessonType.flashcards.label == "Fiszki")
    #expect(LessonType.video.label == "Wideo")
    #expect(LessonType.matching.label == "Dopasowanie")
    #expect(LessonType.quiz.label == "Quiz")
}

@Test func wordCountPlural() {
    #expect(lesson("x", words: 0).wordCountText == nil)
    #expect(lesson("x", words: 1).wordCountText == "1 słówko")
    #expect(lesson("x", words: 2).wordCountText == "2 słówka")
    #expect(lesson("x", words: 5).wordCountText == "5 słówek")
    #expect(lesson("x", words: 12).wordCountText == "12 słówek")
    #expect(lesson("x", words: 22).wordCountText == "22 słówka")
}

@Test func lessonDecodesType() throws {
    let json = """
    {
      "id": "les_3", "title": "Na targu", "level": "A1", "durationMinutes": 5,
      "words": [], "type": "matching", "imageName": "lesson-market"
    }
    """
    let decoded = try JSONDecoder().decode(Lesson.self, from: Data(json.utf8))

    #expect(decoded.type == .matching)
    #expect(decoded.imageName == "lesson-market")
    #expect(decoded.video == nil)
}

@Test func bundledDataDecodes() throws {
    // Prawdziwy data.json z aplikacji: każda lekcja musi mieć typ i miniaturę.
    // Lokalny harness kopiuje data.json obok testów; w repo leży w Lingo/DataModel.
    let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    let sibling = testsDir.appendingPathComponent("data.json")
    let url = FileManager.default.fileExists(atPath: sibling.path)
        ? sibling
        : testsDir.appendingPathComponent("../Lingo/DataModel/data.json")
    let categories = try JSONDecoder().decode([Lingo.Category].self, from: Data(contentsOf: url))

    let food = try #require(categories.first { $0.id == "cat_1" })
    #expect(food.lessons.count == 6)
    #expect(food.lessons.contains { $0.level == "A2" })
    #expect(food.lessons.first { $0.id == "les_2" }?.type == .video)
}
