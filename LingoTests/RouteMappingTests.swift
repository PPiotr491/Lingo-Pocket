import Testing
@testable import Lingo

// Który ekran otwiera wiersz listy dla danego typu lekcji.

private func lesson(_ type: LessonType) -> Lesson {
    Lesson(
        id: "les_\(type.rawValue)", title: "Lekcja", level: "A1", durationMinutes: 5,
        words: [], video: nil, type: type, imageName: "lesson-market"
    )
}

@Test func flashcardsLessonOpensFlashcards() {
    let l = lesson(.flashcards)
    #expect(AppRoute.route(for: l) == .flashcards(l))
}

@Test func videoLessonOpensVideo() {
    let l = lesson(.video)
    #expect(AppRoute.route(for: l) == .video(l))
}

@Test func matchingLessonOpensMatching() {
    let l = lesson(.matching)
    #expect(AppRoute.route(for: l) == .matching(l))
}

@Test func profileRouteCarriesUsername() {
    #expect(AppRoute.profile(username: "Ola") == .profile(username: "Ola"))
    #expect(AppRoute.profile(username: "Ola") != .profile(username: "Ala"))
}

@Test func quizLessonOpensQuiz() {
    let l = lesson(.quiz)
    #expect(AppRoute.route(for: l) == .quiz(l))
}
