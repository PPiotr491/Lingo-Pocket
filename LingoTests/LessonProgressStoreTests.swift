import Foundation
import Testing
@testable import Lingo

// Testy magazynu ukończonych lekcji; każdy test ma własny, pusty UserDefaults.

private func freshDefaults() -> UserDefaults {
    let suite = "LessonProgressStoreTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

private func lesson(_ id: String, wordCount: Int = 0) -> Lesson {
    Lesson(
        id: id, title: id, level: "A1", durationMinutes: 5,
        words: (0..<wordCount).map {
            Word(id: "\(id)_w\($0)", englishTerm: "w\($0)", transcription: "", translation: "s\($0)",
                 imageName: "word-apple", audioName: "w\($0)")
        },
        video: nil, type: .matching, imageName: "lesson-market"
    )
}

// MARK: - Podpięcie licznika celu dnia (ProgressManager) przez reportCompletions

@Test func reportCompletionsPassesWordCount() {
    let store = LessonProgressStore(defaults: freshDefaults())
    var reported: [Int] = []
    store.reportCompletions { reported.append($0) }

    store.markCompleted(lesson("les_1", wordCount: 3))

    #expect(reported == [3])
}

@Test func repeatCompletionReportsAgain() {
    let store = LessonProgressStore(defaults: freshDefaults())
    var reported: [Int] = []
    store.reportCompletions { reported.append($0) }

    store.markCompleted(lesson("les_1", wordCount: 3))
    store.markCompleted(lesson("les_1", wordCount: 3))

    #expect(reported == [3, 3])
    #expect(store.completedIDs == ["les_1"])
}

@Test func lessonWithoutWordsReportsZero() {
    let store = LessonProgressStore(defaults: freshDefaults())
    var reported: [Int] = []
    store.reportCompletions { reported.append($0) }

    store.markCompleted(lesson("les_video"))

    #expect(reported == [0])
}

@Test func reconnectReplacesPreviousReceiver() {
    let store = LessonProgressStore(defaults: freshDefaults())
    var first: [Int] = []
    var second: [Int] = []
    store.reportCompletions { first.append($0) }
    store.reportCompletions { second.append($0) }

    store.markCompleted(lesson("les_1", wordCount: 3))

    #expect(first.isEmpty)
    #expect(second == [3])
}

@Test func startsEmpty() {
    let store = LessonProgressStore(defaults: freshDefaults())

    #expect(store.completedIDs.isEmpty)
    #expect(!store.isCompleted(lesson("les_1")))
}

@Test func markCompletedPersists() {
    let defaults = freshDefaults()
    LessonProgressStore(defaults: defaults).markCompleted(lesson("les_1"))

    let reloaded = LessonProgressStore(defaults: defaults)

    #expect(reloaded.isCompleted(lesson("les_1")))
    #expect(!reloaded.isCompleted(lesson("les_2")))
}

@Test func markCompletedIsIdempotent() {
    let store = LessonProgressStore(defaults: freshDefaults())

    store.markCompleted(lesson("les_1"))
    store.markCompleted(lesson("les_1"))

    #expect(store.completedIDs == ["les_1"])
}

@Test func hookFiresOnEveryCall() {
    let store = LessonProgressStore(defaults: freshDefaults())
    var reported: [String] = []
    store.onCompleted = { reported.append($0.id) }

    store.markCompleted(lesson("les_1"))
    store.markCompleted(lesson("les_1"))

    #expect(reported == ["les_1", "les_1"])
}
