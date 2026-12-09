import Testing
@testable import Lingo

// Talia fiszek: „Znam” odkłada kartę, „Nie znam” przenosi ją na koniec (bez SwiftUI).

private func words(_ n: Int) -> [Word] {
    (0..<n).map {
        Word(id: "w\($0)", englishTerm: "word\($0)", transcription: "", translation: "słowo\($0)",
             imageName: "word-apple", audioName: "w\($0)")
    }
}

@Test func startsWithFirstCard() {
    let d = FlashcardDeck(words: words(3))
    #expect(d.currentWord?.id == "w0")
    #expect(d.progressText == "Znasz 0 z 3")
    #expect(d.progressValue == 0 && !d.isFinished)
}

@Test func knownRemovesCard() {
    var d = FlashcardDeck(words: words(3))
    d.markKnown()
    #expect(d.currentWord?.id == "w1" && d.knownCount == 1)
    #expect(d.progressText == "Znasz 1 z 3")
}

@Test func unknownMovesCardToEndAndCounts() {
    var d = FlashcardDeck(words: words(3))
    d.markUnknown()
    #expect(d.queue.map(\.id) == ["w1", "w2", "w0"])
    #expect(d.unknownTaps == 1 && d.repeatedWordIDs == ["w0"])
}

@Test func sameCardUnknownTwiceCountsTapsNotWords() {
    var d = FlashcardDeck(words: words(1))
    d.markUnknown()
    d.markUnknown()
    #expect(d.unknownTaps == 2 && d.repeatedWordIDs.count == 1 && d.knownFirstTimeCount == 0)
}

@Test func lastCardUnknownComesBackImmediately() {
    var d = FlashcardDeck(words: words(1))
    d.markUnknown()
    #expect(d.currentWord?.id == "w0" && !d.isFinished)
}

@Test func finishesOnlyWhenAllKnown() {
    var d = FlashcardDeck(words: words(2))
    d.markUnknown()
    d.markKnown()
    #expect(!d.isFinished)
    d.markKnown()
    #expect(d.isFinished && d.progressValue == 1.0 && d.knownFirstTimeCount == 1)
}

@Test func emptyDeckIsNotFinished() {
    var d = FlashcardDeck(words: [])
    d.markKnown()
    d.markUnknown()
    #expect(d.currentWord == nil && !d.isFinished && d.progressValue == 0 && d.unknownTaps == 0)
}
