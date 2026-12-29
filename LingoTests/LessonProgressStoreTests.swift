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

private func lesson(_ id: String) -> Lesson {
    Lesson(
        id: id, title: id, level: "A1", durationMinutes: 5,
        words: [], video: nil, type: .matching, imageName: "lesson-market"
    )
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

@Test func resetClearsCompletedLessons() {
    let defaults = freshDefaults()
    let store = LessonProgressStore(defaults: defaults)
    store.markCompleted(lesson("les_1"))

    store.reset()

    #expect(store.completedIDs.isEmpty)
    #expect(LessonProgressStore(defaults: defaults).completedIDs.isEmpty)
}
