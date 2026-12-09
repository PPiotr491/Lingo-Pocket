import Foundation

/// Ekrany w stosie nawigacji (`ContentView.Route` to alias tego typu).
enum AppRoute: Hashable {
    case home
    case lessons(Category)
    case flashcards(Lesson)
    case video(Lesson)
    case matching(Lesson)
    case quiz(Lesson)
    /// Ekran 07 – Profil; imię z nagłówka HomeView.
    case profile(username: String)

    /// Ekran otwierany z wiersza listy lekcji – każdy typ lekcji ma swój ekran.
    static func route(for lesson: Lesson) -> AppRoute {
        switch lesson.type {
        case .flashcards: return .flashcards(lesson)
        case .video: return .video(lesson)
        case .matching: return .matching(lesson)
        case .quiz: return .quiz(lesson)
        }
    }
}
