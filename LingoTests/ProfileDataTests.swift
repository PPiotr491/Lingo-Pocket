import Testing
@testable import Lingo

// Teksty kafelków profilu i przykładowe dane z makiety (bez SwiftUI).

@Test func tilesShowStatsInOrder() {
    let t = ProfileStats.tiles(streak: 7, words: 126, lessons: 14)
    #expect(t.map(\.value) == ["7 dni", "126", "14"])
    #expect(t.map(\.label) == ["Seria", "Słówka", "Lekcje"])
}

@Test func streakTileUsesPolishPlural() {
    let values = [0, 1, 2, 5, 22].map { ProfileStats.tiles(streak: $0, words: 0, lessons: 0)[0].value }
    #expect(values == ["0 dni", "1 dzień", "2 dni", "5 dni", "22 dni"])
}

@Test func sampleWeekMatchesMockup() {
    #expect(ProfileSampleData.week.map(\.day) == ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"])
    #expect(studyMinutesText(ProfileSampleData.week) == "52 min nauki")
}

@Test func barRatiosAreRelativeToMax() {
    let r = barRatios([DailyStudy(day: "A", minutes: 6), DailyStudy(day: "B", minutes: 12)])
    #expect(r == [0.5, 1.0])
}

@Test func barRatiosHandleAllZero() {
    #expect(barRatios([DailyStudy(day: "A", minutes: 0), DailyStudy(day: "B", minutes: 0)]) == [0, 0])
}

@Test func sampleBadgesMatchMockup() {
    #expect(ProfileSampleData.badges.map(\.title) == ["Seria 7 dni", "100 słówek", "Mistrz quizu", "Seria 30 dni"])
    #expect(ProfileSampleData.badges.map(\.isEarned) == [true, true, true, false])
    #expect(badgesSummaryText(ProfileSampleData.badges, total: ProfileSampleData.totalBadges) == "Zdobyte: 3 z 12")
}
