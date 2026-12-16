import Foundation

struct Word: Codable, Identifiable, Hashable {
    let id: String
    let englishTerm: String
    let transcription: String
    let translation: String
    let imageName: String
    let audioName: String
}

struct Lesson: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let level: String
    let durationMinutes: Int
    let words: [Word]
    let video: VideoContent?
    /// Rodzaj lekcji – decyduje, który ekran otwiera wiersz na liście.
    let type: LessonType
    /// Miniatura lekcji na liście (assety `lesson-*`).
    let imageName: String
    /// Pula słów quizu (tylko lekcje typu `quiz`); brak klucza w JSON-ie → nil.
    /// Ostatnia z domyślnym nil, żeby istniejące wywołania `Lesson(...)` się nie zmieniały.
    var quiz: QuizContent? = nil
}

/// Sekcja `quiz` lekcji: pula słów, z której aplikacja losuje pytania.
struct QuizContent: Codable, Hashable {
    let words: [QuizWord]
}

/// Słowo z puli quizu – jeden obrazek do wyboru.
struct QuizWord: Codable, Identifiable, Hashable {
    let id: String
    let word: String
    let translation: String
    let imageName: String
}

enum LessonType: String, Codable, Hashable {
    case flashcards, video, matching, quiz

    var label: String {
        switch self {
        case .flashcards: return "Fiszki"
        case .video: return "Wideo"
        case .matching: return "Dopasowanie"
        case .quiz: return "Quiz"
        }
    }
}

/// Filtr poziomu na liście lekcji.
enum LessonFilter: CaseIterable, Hashable {
    case all, a1, a2

    var label: String {
        switch self {
        case .all: return "Wszystkie"
        case .a1: return "A1"
        case .a2: return "A2"
        }
    }

    func matches(_ lesson: Lesson) -> Bool {
        switch self {
        case .all: return true
        case .a1: return lesson.level == "A1"
        case .a2: return lesson.level == "A2"
        }
    }
}

/// Postęp kategorii: ile lekcji ukończono z wszystkich.
struct CategoryProgress: Equatable {
    let completed: Int
    let total: Int

    var percent: Int {
        guard total > 0 else { return 0 }
        return Int((Double(completed) / Double(total) * 100).rounded())
    }

    var text: String {
        "Ukończono \(completed) z \(total) lekcji"
    }
}

/// Odmiana rzeczownika po liczbie: one (1), few (2–4 poza 12–14), many (reszta).
func polishPlural(_ count: Int, one: String, few: String, many: String) -> String {
    let lastDigit = count % 10
    let lastTwo = count % 100
    if count == 1 { return one }
    if (2...4).contains(lastDigit) && !(12...14).contains(lastTwo) { return few }
    return many
}

struct Category: Codable, Identifiable, Hashable {
    let id: String
    let title: String
    let imageName: String
    let lessons: [Lesson]
}

extension Category {
    /// Odmiana: „1 lekcja”, „2–4 lekcje”, „5+ lekcji” (z wyjątkiem 12–14).
    var lessonCountText: String {
        let count = lessons.count
        let lastDigit = count % 10
        let lastTwo = count % 100
        if count == 1 { return "1 lekcja" }
        if (2...4).contains(lastDigit) && !(12...14).contains(lastTwo) {
            return "\(count) lekcje"
        }
        return "\(count) lekcji"
    }

    /// Postęp liczony tylko z lekcji tej kategorii (id spoza niej są ignorowane).
    func progress(completedIDs: Set<String>) -> CategoryProgress {
        let done = lessons.filter { completedIDs.contains($0.id) }.count
        return CategoryProgress(completed: done, total: lessons.count)
    }
}

enum SubtitleLanguage: String, CaseIterable, Hashable {
    case english, polish, off

    var label: String {
        switch self {
        case .english: return "EN"
        case .polish: return "PL"
        case .off: return "Wyłącz"
        }
    }
}

struct SubtitleLine: Codable, Hashable {
    let start: Double
    let end: Double
    let en: String
    let pl: String
}

struct VideoContent: Codable, Hashable {
    let fileName: String
    let title: String
    let description: String
    let subtitles: [SubtitleLine]

    /// Kwestia widoczna w danej chwili: początek włącznie, koniec rozłącznie.
    func subtitle(at time: Double, language: SubtitleLanguage) -> String? {
        guard language != .off,
              let line = subtitles.first(where: { time >= $0.start && time < $0.end })
        else { return nil }
        return language == .english ? line.en : line.pl
    }
}

extension Lesson {
    /// „1 nowe słówko”, „2–4 nowe słówka” (poza 12–14), reszta „nowych słówek”; brak słówek → nil.
    var newWordsText: String? {
        let count = words.count
        if count == 0 { return nil }
        let lastDigit = count % 10
        let lastTwo = count % 100
        if count == 1 { return "1 nowe słówko" }
        if (2...4).contains(lastDigit) && !(12...14).contains(lastTwo) {
            return "\(count) nowe słówka"
        }
        return "\(count) nowych słówek"
    }

    /// „1 słówko”, „2 słówka”, „5 słówek”; brak słówek → nil.
    var wordCountText: String? {
        let count = words.count
        guard count > 0 else { return nil }
        return "\(count) " + polishPlural(count, one: "słówko", few: "słówka", many: "słówek")
    }

    /// Opis w wierszu listy, np. „8 słówek · 5 min · Fiszki” (bez segmentu słówek, gdy ich brak).
    var metaText: String {
        [wordCountText, "\(durationMinutes) min", type.label]
            .compactMap { $0 }
            .joined(separator: " · ")
    }
}

/// Czas filmu jako m:ss, z ucięciem ułamka sekundy.
func formattedVideoDuration(_ seconds: Double) -> String {
    guard seconds.isFinite else { return "0:00" }
    let total = max(0, Int(seconds))
    return String(format: "%d:%02d", total / 60, total % 60)
}
