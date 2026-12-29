import Testing
@testable import Lingo

// Teksty kafelków, wykresu i podpisu profilu (bez SwiftUI).

@Test func tilesShowStatsInOrder() {
    let t = ProfileStats.tiles(streak: 7, words: 126, lessons: 14)
    #expect(t.map(\.value) == ["7 dni", "126", "14"])
    #expect(t.map(\.label) == ["Seria", "Słówka", "Lekcje"])
}

@Test func streakTileUsesPolishPlural() {
    let values = [0, 1, 2, 5, 22].map { ProfileStats.tiles(streak: $0, words: 0, lessons: 0)[0].value }
    #expect(values == ["0 dni", "1 dzień", "2 dni", "5 dni", "22 dni"])
}

@Test func studyMinutesAreSummed() {
    #expect(studyMinutesText([DailyStudy(day: "Pn", minutes: 40), DailyStudy(day: "Wt", minutes: 12)]) == "52 min nauki")
}

@Test func barRatiosAreRelativeToMax() {
    let r = barRatios([DailyStudy(day: "A", minutes: 6), DailyStudy(day: "B", minutes: 12)])
    #expect(r == [0.5, 1.0])
}

@Test func barRatiosHandleAllZero() {
    #expect(barRatios([DailyStudy(day: "A", minutes: 0), DailyStudy(day: "B", minutes: 0)]) == [0, 0])
}

@Test func levelTextShowsStartDateWhenKnown() {
    #expect(profileLevelText(since: nil) == "Poziom A1")
    #expect(profileLevelText(since: "12 października") == "Poziom A1 · uczy się od 12 października")
}
