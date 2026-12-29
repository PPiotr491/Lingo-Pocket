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

    /// Czy ekran jest lekcją – czas nauki liczy się tylko na takich ekranach.
    var isLesson: Bool {
        switch self {
        case .flashcards, .video, .matching, .quiz: return true
        case .home, .lessons, .profile: return false
        }
    }

    /// Ekran otwierany z wiersza listy lekcji – każdy typ lekcji ma swój ekran.
    static func route(for lesson: Lesson) -> AppRoute {
        switch lesson.type {
        case .flashcards: return .flashcards(lesson)
        case .video: return .video(lesson)
        case .matching: return .matching(lesson)
        case .quiz: return .quiz(lesson)
        }
    }

    /// Kolejny krok tej samej lekcji: po filmie ze słówkami – dopasowanie; inaczej nil.
    static func nextStep(after lesson: Lesson) -> AppRoute? {
        guard lesson.type == .video, !lesson.words.isEmpty else { return nil }
        return .matching(lesson)
    }

    /// Stos po „Przejdź do lekcji”: film na wierzchu zamieniony na kolejny krok.
    /// Gdy na wierzchu nie ma już tego filmu (np. drugi tap), stos zostaje bez zmian.
    static func path(_ path: [AppRoute], continuingFrom lesson: Lesson) -> [AppRoute] {
        guard path.last == .video(lesson), let next = nextStep(after: lesson) else { return path }
        var result = path
        result[result.count - 1] = next
        return result
    }
}
