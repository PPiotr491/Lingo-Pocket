import Testing
@testable import Lingo

// Który ekran otwiera wiersz listy dla danego typu lekcji.

private func lesson(_ type: LessonType, words: Int = 0) -> Lesson {
    Lesson(
        id: "les_\(type.rawValue)", title: "Lekcja", level: "A1", durationMinutes: 5,
        words: (0..<words).map {
            Word(id: "w\($0)", englishTerm: "w\($0)", transcription: "", translation: "s\($0)",
                 imageName: "word-apple", audioName: "w\($0)")
        },
        video: nil, type: type, imageName: "lesson-market"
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

// Film ze słówkami prowadzi do dopasowania jako krok tej samej lekcji.

@Test func videoWithWordsContinuesToMatching() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.nextStep(after: l) == .matching(l))
}

@Test func videoWithoutWordsHasNoNextStep() {
    #expect(AppRoute.nextStep(after: lesson(.video)) == nil)
}

@Test func otherLessonTypesHaveNoNextStep() {
    for type in [LessonType.flashcards, .matching, .quiz] {
        #expect(AppRoute.nextStep(after: lesson(type, words: 2)) == nil)
    }
}

@Test func continuingReplacesVideoWithMatching() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.path([.home, .video(l)], continuingFrom: l) == [.home, .matching(l)])
}

@Test func continuingTwiceDoesNothing() {
    let l = lesson(.video, words: 2)
    let once = AppRoute.path([.home, .video(l)], continuingFrom: l)
    #expect(AppRoute.path(once, continuingFrom: l) == once)
}

@Test func continuingIgnoresOtherTop() {
    let l = lesson(.video, words: 2)
    #expect(AppRoute.path([.home], continuingFrom: l) == [.home])
}

// MARK: - Czas nauki liczy się tylko na ekranach lekcji

@Test func onlyLessonScreensCountAsStudying() {
    let l = lesson(.flashcards)
    #expect([AppRoute.flashcards(l), .video(l), .matching(l), .quiz(l)].map(\.isLesson) == [true, true, true, true])
    #expect(!AppRoute.home.isLesson)
    #expect(!AppRoute.profile(username: "Ola").isLesson)
    #expect(!AppRoute.lessons(Lingo.Category(id: "c", title: "", imageName: "", lessons: [])).isLesson)
}
