import Foundation
import Observation

/// Wynik ukończonej lekcji potrzebny do statystyk.
enum LessonResult: Equatable {
    case finished
    case quiz(mistakes: Int)
    case matching(mistakes: Int)
}

/// Zebrane statystyki nauki – dokładnie to, co trafia do UserDefaults.
struct StudyRecord: Codable, Equatable {
    /// Sekundy nauki w danym dniu; klucz „2026-12-29”.
    var secondsByDay: [String: Double] = [:]
    var firstLessonDate: Date?
    /// Quizy ukończone na 100% i dopasowania bez pomyłek (razem z powtórkami).
    var flawlessQuizzes = 0
    var flawlessMatchings = 0
    /// Zdobyte odznaki; raz zdobyta zostaje, nawet gdy warunek przestanie być spełniony.
    var earnedBadgeIDs: Set<String> = []

    var totalSeconds: Double { secondsByDay.values.reduce(0, +) }
}

/// Zbiera czas nauki, wyniki lekcji i zdobyte odznaki (zapis w UserDefaults).
/// Zgłasza je `ContentView`; Profil tylko czyta stan.
@Observable
final class StudyStatsStore {
    private static let storageKey = "studyRecord"

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let calendar: Calendar
    /// Początek trwającego odcinka nauki; nil poza lekcją i w tle.
    @ObservationIgnored private var studyStart: Date?

    private(set) var record: StudyRecord

    init(defaults: UserDefaults = .standard, calendar: Calendar = Calendar(identifier: .gregorian)) {
        self.defaults = defaults
        self.calendar = calendar
        record = defaults.data(forKey: Self.storageKey)
            .flatMap { try? JSONDecoder().decode(StudyRecord.self, from: $0) } ?? StudyRecord()
    }

    // MARK: - Czas nauki

    func startStudying(at date: Date = Date()) {
        if studyStart == nil { studyStart = date }
    }

    /// Dolicza czas od `startStudying`; nauka przez północ dzieli się na oba dni.
    func stopStudying(at end: Date = Date()) {
        guard var start = studyStart else { return }
        studyStart = nil
        while start < end {
            let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: start)) ?? end
            let partEnd = min(end, nextDay)
            record.secondsByDay[dayKey(start), default: 0] += partEnd.timeIntervalSince(start)
            start = partEnd
        }
        save()
    }

    /// Ostatnie 7 dni kończące się w dniu `date`, od najstarszego.
    func lastWeek(endingAt date: Date = Date()) -> [DailyStudy] {
        let dayNames = ["Nd", "Pn", "Wt", "Śr", "Cz", "Pt", "So"]
        return (0..<7).reversed().compactMap { daysAgo in
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: date) else { return nil }
            let seconds = record.secondsByDay[dayKey(day)] ?? 0
            return DailyStudy(
                day: dayNames[calendar.component(.weekday, from: day) - 1],
                minutes: Int((seconds / 60).rounded())
            )
        }
    }

    // MARK: - Ukończone lekcje

    func recordCompletion(_ result: LessonResult, at date: Date = Date()) {
        if record.firstLessonDate == nil { record.firstLessonDate = date }
        switch result {
        case .quiz(mistakes: 0): record.flawlessQuizzes += 1
        case .matching(mistakes: 0): record.flawlessMatchings += 1
        case .finished, .quiz, .matching: break
        }
        save()
    }

    /// „12 października”, a w innym roku „12 października 2026”; nil przed pierwszą lekcją.
    func learningSinceText(now: Date = Date()) -> String? {
        guard let first = record.firstLessonDate else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "pl_PL")
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.dateFormat = calendar.isDate(first, equalTo: now, toGranularity: .year) ? "d MMMM" : "d MMMM yyyy"
        return formatter.string(from: first)
    }

    // MARK: - Odznaki

    /// Dopisuje odznaki, których warunki są teraz spełnione; zdobytych nigdy nie odbiera.
    func refreshBadges(_ stats: AchievementStats) {
        let earned = Set(Achievement.all.filter { $0.isEarned(stats) }.map(\.id))
        guard !earned.isSubset(of: record.earnedBadgeIDs) else { return }
        record.earnedBadgeIDs.formUnion(earned)
        save()
    }

    func reset() {
        studyStart = nil
        record = StudyRecord()
        defaults.removeObject(forKey: Self.storageKey)
    }

    // MARK: - Pomocnicze

    private func save() {
        defaults.set(try? JSONEncoder().encode(record), forKey: Self.storageKey)
    }

    private func dayKey(_ date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}
