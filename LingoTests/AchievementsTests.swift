import Foundation
import Testing
@testable import Lingo

// Liczenie różnych słówek i warunki odznak (bez SwiftUI).

private func lesson(_ id: String, terms: [String] = []) -> Lesson {
    Lesson(
        id: id, title: id, level: "A1", durationMinutes: 5,
        words: terms.map {
            Word(id: "\(id)_\($0)", englishTerm: $0, transcription: "", translation: "", imageName: "", audioName: "")
        },
        video: nil, type: .flashcards, imageName: ""
    )
}

private func category(_ id: String, _ lessons: [Lesson]) -> Lingo.Category {
    Lingo.Category(id: id, title: id, imageName: "", lessons: lessons)
}

/// Kategoria z jedną ukończoną lekcją o `count` słówkach i jedną nieukończoną.
private func earned(
    streak: Int = 0, words: Int = 0, lessons: Int = 0, seconds: Double = 0, quizzes: Int = 0, matchings: Int = 0
) -> Set<String> {
    let learned = lesson("done", terms: (0..<words).map { "word\($0)" })
    let record = StudyRecord(
        secondsByDay: ["2026-12-29": seconds], flawlessQuizzes: quizzes, flawlessMatchings: matchings
    )
    let stats = AchievementStats(
        streak: streak, lessons: lessons, categories: [category("c", [learned, lesson("open")])],
        completedIDs: ["done"], record: record
    )
    return Set(Achievement.all.filter { $0.isEarned(stats) }.map(\.id))
}

// MARK: - Słówka

@Test func learnedWordsAreDistinct() {
    let categories = [
        category("c1", [lesson("a", terms: ["bread", "milk"]), lesson("b", terms: ["Bread", "tea"])]),
        category("c2", [lesson("c", terms: ["milk"]), lesson("d", terms: ["ticket"])]),
    ]

    #expect(learnedWordsCount(in: categories, completedIDs: []) == 0)
    #expect(learnedWordsCount(in: categories, completedIDs: ["a", "b", "c"]) == 3)
    #expect(learnedWordsCount(in: categories, completedIDs: ["a", "usunieta"]) == 2)
}

// MARK: - Progi odznak

@Test func streakBadges() {
    #expect(earned(streak: 2).isEmpty)
    #expect(earned(streak: 3) == ["streak3"])
    #expect(earned(streak: 7) == ["streak3", "streak7"])
    #expect(earned(streak: 30) == ["streak3", "streak7", "streak30"])
}

@Test func wordBadges() {
    #expect(earned(words: 9).isEmpty)
    #expect(earned(words: 10) == ["words10"])
    #expect(earned(words: 25) == ["words10", "words25"])
    #expect(earned(words: 50) == ["words10", "words25", "words50"])
}

@Test func lessonBadges() {
    #expect(earned(lessons: 1) == ["firstLesson"])
    #expect(earned(lessons: 24) == ["firstLesson"])
    #expect(earned(lessons: 25) == ["firstLesson", "lessons25"])
}

@Test func timeAndFlawlessBadges() {
    #expect(earned(seconds: 3599).isEmpty)
    #expect(earned(seconds: 3600) == ["hour"])
    #expect(earned(quizzes: 1) == ["quizMaster"])
    #expect(earned(matchings: 1) == ["matchingFlawless"])
}

@Test func categoryBadgeNeedsEveryLesson() {
    func isEarned(_ categories: [Lingo.Category], _ completed: Set<String>) -> Bool {
        AchievementStats(streak: 0, lessons: 0, categories: categories, completedIDs: completed, record: StudyRecord())
            .hasCompletedCategory
    }
    let food = category("c1", [lesson("a"), lesson("b")])
    #expect(!isEarned([food], ["a"]))
    #expect(isEarned([food], ["a", "b"]))
    #expect(!isEarned([category("pusta", [])], ["a"]))
}

// MARK: - Lista w Profilu

@Test func badgesFollowDesignOrder() {
    let badges = Achievement.badges(earnedIDs: ["streak7", "quizMaster"])

    #expect(badges.map(\.title) == [
        "Seria 3 dni", "Seria 7 dni", "Seria 30 dni", "Godzina nauki",
        "10 słówek", "25 słówek", "50 słówek", "Cała kategoria",
        "Pierwsza lekcja", "25 lekcji", "Mistrz quizu", "Bez pomyłek",
    ])
    #expect(Set(badges.map(\.id)).count == 12)
    #expect(badges.filter(\.isEarned).map(\.id) == ["streak7", "quizMaster"])
    #expect(badgesSummaryText(badges) == "Zdobyte: 2 z 12")
}

@Test func bundledDataAllowsAllWordBadges() throws {
    // Odznaki za słówka muszą być osiągalne na prawdziwym data.json.
    let testsDir = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    let sibling = testsDir.appendingPathComponent("data.json")
    let url = FileManager.default.fileExists(atPath: sibling.path)
        ? sibling
        : testsDir.appendingPathComponent("../Lingo/DataModel/data.json")
    let categories = try JSONDecoder().decode([Lingo.Category].self, from: Data(contentsOf: url))
    let allIDs = Set(categories.flatMap(\.lessons).map(\.id))

    #expect(learnedWordsCount(in: categories, completedIDs: allIDs) >= 50)
}
