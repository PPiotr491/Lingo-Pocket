import Testing
@testable import Lingo

// Losowanie pytań quizu z puli słów i przechodzenie przez quiz (bez SwiftUI).

private func pool(_ n: Int) -> [QuizWord] {
    (0..<n).map { QuizWord(id: "w\($0)", word: "word\($0)", translation: "słowo\($0)", imageName: "quiz-\($0)") }
}

private func wrongOption(in session: QuizSession) -> QuizWord {
    let q = session.currentQuestion!
    return q.options.first { $0.id != q.answer.id }!
}

// MARK: - Losowanie

@Test func everyWordIsAnswerOnce() {
    let qs = QuizSession.makeQuestions(from: pool(6))
    #expect(qs.count == 6)
    #expect(Set(qs.map(\.answer.id)) == Set(pool(6).map(\.id)))
}

@Test func questionHasFourUniqueOptionsWithAnswer() {
    for q in QuizSession.makeQuestions(from: pool(6)) {
        #expect(q.options.count == 4)
        #expect(Set(q.options.map(\.id)).count == 4)
        #expect(q.options.contains(q.answer))
    }
}

@Test func smallPoolUsesAllWords() {
    for q in QuizSession.makeQuestions(from: pool(3)) {
        #expect(Set(q.options.map(\.id)) == ["w0", "w1", "w2"])
    }
}

@Test func emptyPoolHasNoQuestions() {
    let s = QuizSession(words: [])
    #expect(s.questions.isEmpty && s.currentQuestion == nil && s.progressValue == 0)
}

@Test func questionOrderVaries() {
    // 50 losowań z 6 słów: szansa na tę samą kolejność za każdym razem jest pomijalna
    let orders = Set((0..<50).map { _ in QuizSession.makeQuestions(from: pool(6)).map(\.answer.id) })
    #expect(orders.count > 1)
}

@Test func optionOrderVaries() {
    let orders = Set((0..<50).map { _ in QuizSession.makeQuestions(from: pool(4))[0].options.map(\.id) })
    #expect(orders.count > 1)
}

// MARK: - Przechodzenie przez quiz

@Test func startsAtFirstQuestion() {
    let s = QuizSession(words: pool(2))
    #expect(s.currentIndex == 0 && !s.isAnswered)
    #expect(s.progressText == "Pytanie 1 z 2")
    #expect(s.correctText == "0 poprawnych")
    #expect(s.progressValue == 0.5)
}

@Test func correctAnswerCounts() {
    var s = QuizSession(words: pool(4))
    s.select(s.currentQuestion!.answer)
    #expect(s.isAnswered && s.isCurrentAnswerCorrect)
    #expect(s.correctCount == 1 && s.correctText == "1 poprawna")
}

@Test func wrongAnswerDoesNotCount() {
    var s = QuizSession(words: pool(4))
    s.select(wrongOption(in: s))
    #expect(s.isAnswered && !s.isCurrentAnswerCorrect && s.correctCount == 0)
}

@Test func selectingAgainIsIgnored() {
    var s = QuizSession(words: pool(4))
    let wrong = wrongOption(in: s)
    s.select(wrong)
    s.select(s.currentQuestion!.answer)
    #expect(s.selectedOptionID == wrong.id && s.correctCount == 0)
}

@Test func advanceNeedsAnswer() {
    var s = QuizSession(words: pool(2))
    s.advance()
    #expect(s.currentIndex == 0)
}

@Test func advanceMovesToNextAndClearsSelection() {
    var s = QuizSession(words: pool(2))
    s.select(s.currentQuestion!.answer)
    s.advance()
    #expect(s.currentIndex == 1 && !s.isAnswered)
    #expect(s.progressText == "Pytanie 2 z 2" && s.isLastQuestion && s.progressValue == 1.0)
}

@Test func advanceStopsAtLastQuestion() {
    var s = QuizSession(words: pool(1))
    s.select(s.currentQuestion!.answer)
    s.advance()
    #expect(s.currentIndex == 0 && s.isAnswered)
}

@Test func correctTextUsesPolishPlural() {
    var s = QuizSession(words: pool(5))
    for i in 0..<5 {
        s.select(s.currentQuestion!.answer)
        if i == 1 { #expect(s.correctText == "2 poprawne") }
        s.advance()
    }
    #expect(s.correctText == "5 poprawnych")
}

// MARK: - Wynik

@Test func wrongAnswerCountsAsMistake() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s))
    #expect(s.mistakesCount == 1 && s.correctCount == 0)
}

@Test func selectingAgainDoesNotAddMistake() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s))
    s.select(wrongOption(in: s))
    s.select(s.currentQuestion!.answer)
    #expect(s.mistakesCount == 1 && s.correctCount == 0)
}

@Test func accuracyIsRounded() {
    // 2 poprawne z 3 → 66,67% → 67
    var s = QuizSession(words: pool(3))
    s.select(s.currentQuestion!.answer); s.advance()
    s.select(s.currentQuestion!.answer); s.advance()
    s.select(wrongOption(in: s))
    #expect(s.accuracyPercent == 67 && s.mistakesCount == 1)
}

@Test func allWrongGivesZeroAccuracy() {
    var s = QuizSession(words: pool(2))
    s.select(wrongOption(in: s)); s.advance()
    s.select(wrongOption(in: s))
    #expect(s.accuracyPercent == 0 && s.mistakesCount == 2)
}

@Test func emptyQuizHasZeroAccuracy() {
    let s = QuizSession(words: [])
    #expect(s.accuracyPercent == 0 && s.mistakesCount == 0)
}
