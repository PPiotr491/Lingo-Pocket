import Foundation

/// Ekrany w stosie nawigacji (`ContentView.Route` to alias tego typu).
enum AppRoute: Hashable {
    case home
    case lessons(Category)
    case flashcards(Lesson)
    case video(Lesson)
    case matching(Lesson)

    /// Ekran otwierany z wiersza listy lekcji; nil, gdy typ nie ma jeszcze ekranu sterowanego lekcją (quiz).
    static func route(for lesson: Lesson) -> AppRoute? {
        switch lesson.type {
        case .flashcards: return .flashcards(lesson)
        case .video: return .video(lesson)
        case .matching: return .matching(lesson)
        case .quiz: return nil
        }
    }
}
