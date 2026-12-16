import Foundation

/// Pytanie wylosowane z puli słów quizu (nie pochodzi wprost z JSON-a).
struct QuizQuestion: Identifiable, Equatable {
    /// Słowo, którego obrazek trzeba wskazać.
    let answer: QuizWord
    /// Obrazki do wyboru: zawierają `answer`, w losowej kolejności.
    let options: [QuizWord]

    var id: String { answer.id }
}

/// Stan jednego podejścia do quizu: wylosowane pytania, bieżące pytanie, wybór i wynik.
/// Losowanie dzieje się raz, w `init` – powtórka quizu to nowa sesja.
struct QuizSession: Equatable {
    let questions: [QuizQuestion]
    private(set) var currentIndex = 0
    private(set) var correctCount = 0
    /// Liczba błędnych odpowiedzi; po ostatnim pytaniu `correctCount + mistakesCount == questions.count`.
    private(set) var mistakesCount = 0
    /// Id wybranej opcji; nil, dopóki bieżące pytanie nie ma odpowiedzi.
    private(set) var selectedOptionID: String?

    init(words: [QuizWord]) {
        questions = Self.makeQuestions(from: words)
    }

    /// Jedno pytanie na każde słowo puli, w losowej kolejności. Opcje: odpowiedź
    /// i losowe inne słowa z puli (razem `optionsPerQuestion`, mniej przy małej puli), przetasowane.
    static func makeQuestions(from words: [QuizWord], optionsPerQuestion: Int = 4) -> [QuizQuestion] {
        let distractorCount = max(0, min(optionsPerQuestion, words.count) - 1)
        return words.shuffled().map { answer in
            let distractors = words.filter { $0.id != answer.id }.shuffled().prefix(distractorCount)
            return QuizQuestion(answer: answer, options: ([answer] + distractors).shuffled())
        }
    }

    var currentQuestion: QuizQuestion? {
        questions.indices.contains(currentIndex) ? questions[currentIndex] : nil
    }

    var isAnswered: Bool { selectedOptionID != nil }

    var isCurrentAnswerCorrect: Bool {
        guard let selectedOptionID else { return false }
        return selectedOptionID == currentQuestion?.answer.id
    }

    var isLastQuestion: Bool { currentIndex >= questions.count - 1 }

    /// „Pytanie 2 z 4”.
    var progressText: String { "Pytanie \(currentIndex + 1) z \(questions.count)" }

    /// „1 poprawna”, „2 poprawne”, „0 poprawnych”.
    var correctText: String {
        "\(correctCount) " + polishPlural(correctCount, one: "poprawna", few: "poprawne", many: "poprawnych")
    }

    /// Numer pytania / liczba pytań; 0 przy pustym quizie.
    var progressValue: Double {
        guard !questions.isEmpty else { return 0 }
        return Double(currentIndex + 1) / Double(questions.count)
    }

    /// Procent poprawnych odpowiedzi względem wszystkich pytań, zaokrąglony; 0 przy pustym quizie.
    var accuracyPercent: Int {
        guard !questions.isEmpty else { return 0 }
        return Int((Double(correctCount) / Double(questions.count) * 100).rounded())
    }

    /// Zapisuje odpowiedź na bieżące pytanie; kolejne wybory w tym pytaniu są ignorowane.
    mutating func select(_ option: QuizWord) {
        guard !isAnswered, let question = currentQuestion else { return }
        selectedOptionID = option.id
        if option.id == question.answer.id {
            correctCount += 1
        } else {
            mistakesCount += 1
        }
    }

    /// Przechodzi do następnego pytania – tylko po odpowiedzi i nie za ostatnim.
    mutating func advance() {
        guard isAnswered, !isLastQuestion else { return }
        currentIndex += 1
        selectedOptionID = nil
    }
}
