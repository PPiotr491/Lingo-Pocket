import Foundation
import Testing
@testable import Lingo

// Magazyn statystyk nauki; każdy test ma własny, pusty UserDefaults i stałą strefę czasową.

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Europe/Warsaw")!
    return calendar
}()

/// 2026-12-29 to wtorek.
private func date(_ day: Int, _ hour: Int = 12, _ minute: Int = 0, month: Int = 12, year: Int = 2026) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

private func freshDefaults() -> UserDefaults {
    let suite = "StudyStatsStoreTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

private func makeStore(_ defaults: UserDefaults = freshDefaults()) -> StudyStatsStore {
    StudyStatsStore(defaults: defaults, calendar: calendar)
}

private func stats(streak: Int, record: StudyRecord = StudyRecord()) -> AchievementStats {
    AchievementStats(streak: streak, lessons: 0, categories: [], completedIDs: [], record: record)
}

// MARK: - Czas nauki

@Test func studyTimeAddsUpWithinDay() {
    let store = makeStore()
    store.startStudying(at: date(29, 10, 0))
    store.stopStudying(at: date(29, 10, 4))
    store.startStudying(at: date(29, 18, 0))
    store.stopStudying(at: date(29, 18, 3))

    #expect(store.lastWeek(endingAt: date(29)).last == DailyStudy(day: "Wt", minutes: 7))
}

@Test func studyAcrossMidnightSplitsDays() {
    let store = makeStore()
    store.startStudying(at: date(28, 23, 50))
    store.stopStudying(at: date(29, 0, 5))

    #expect(store.lastWeek(endingAt: date(29)).suffix(2).map(\.minutes) == [10, 5])
}

@Test func clockMovedBackAddsNothing() {
    let store = makeStore()
    store.startStudying(at: date(29, 12, 0))
    store.stopStudying(at: date(29, 11, 0))

    #expect(store.record.totalSeconds == 0)
}

@Test func repeatedStartDoesNotDoubleCount() {
    let store = makeStore()
    store.startStudying(at: date(29, 12, 0))
    store.startStudying(at: date(29, 12, 5))
    store.stopStudying(at: date(29, 12, 10))
    store.stopStudying(at: date(29, 12, 20))

    #expect(store.record.totalSeconds == 600)
}

@Test func weekEndsTodayAndSkipsOlderDays() {
    let store = makeStore()
    store.startStudying(at: date(22, 10, 0))   // 8 dni wstecz
    store.stopStudying(at: date(22, 10, 30))
    store.startStudying(at: date(23, 10, 0))   // pierwszy dzień okna
    store.stopStudying(at: date(23, 10, 2))

    let week = store.lastWeek(endingAt: date(29))
    #expect(week.map(\.day) == ["Śr", "Cz", "Pt", "So", "Nd", "Pn", "Wt"])
    #expect(week.map(\.minutes) == [2, 0, 0, 0, 0, 0, 0])
}

// MARK: - Ukończone lekcje

@Test func onlyFlawlessResultsCount() {
    let store = makeStore()
    store.recordCompletion(.quiz(mistakes: 1), at: date(29))
    store.recordCompletion(.matching(mistakes: 2), at: date(29))
    store.recordCompletion(.finished, at: date(29))
    #expect(store.record.flawlessQuizzes == 0 && store.record.flawlessMatchings == 0)

    store.recordCompletion(.quiz(mistakes: 0), at: date(29))
    store.recordCompletion(.matching(mistakes: 0), at: date(29))
    #expect(store.record.flawlessQuizzes == 1 && store.record.flawlessMatchings == 1)
}

@Test func learningSinceIsFirstLesson() {
    let store = makeStore()
    #expect(store.learningSinceText(now: date(29)) == nil)

    store.recordCompletion(.finished, at: date(12, month: 10))
    store.recordCompletion(.finished, at: date(29))

    #expect(store.learningSinceText(now: date(29)) == "12 października")
    #expect(store.learningSinceText(now: date(1, month: 1, year: 2027)) == "12 października 2026")
}

// MARK: - Odznaki i zapis

@Test func earnedBadgeStaysAfterStreakIsLost() {
    let store = makeStore()
    store.refreshBadges(stats(streak: 7))
    store.refreshBadges(stats(streak: 0))

    #expect(store.record.earnedBadgeIDs == ["streak3", "streak7"])
}

@Test func recordPersists() {
    let defaults = freshDefaults()
    let store = makeStore(defaults)
    store.startStudying(at: date(29, 12, 0))
    store.stopStudying(at: date(29, 12, 6))
    store.recordCompletion(.quiz(mistakes: 0), at: date(29))
    store.refreshBadges(stats(streak: 3))

    let reloaded = makeStore(defaults)
    #expect(reloaded.record == store.record)
    #expect(reloaded.record.totalSeconds == 360)
}

@Test func resetClearsEverything() {
    let defaults = freshDefaults()
    let store = makeStore(defaults)
    store.startStudying(at: date(29, 10, 0))
    store.stopStudying(at: date(29, 12, 0))
    store.recordCompletion(.quiz(mistakes: 0), at: date(29))
    store.refreshBadges(stats(streak: 30, record: store.record))

    store.reset()
    store.refreshBadges(stats(streak: 0, record: store.record))

    #expect(store.record == StudyRecord())
    #expect(makeStore(defaults).record == StudyRecord())
}
