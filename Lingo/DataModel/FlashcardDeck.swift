import Foundation

/// Talia fiszek jednej lekcji: „Znam” odkłada kartę, „Nie znam” wkłada ją na koniec.
/// Lekcja kończy się, gdy wszystkie karty są „znane”. Kolejność jak w JSON-ie.
struct FlashcardDeck: Equatable {
    let totalCount: Int
    /// Karty do przejścia; pierwsza jest pokazywana.
    private(set) var queue: [Word]
    private(set) var knownCount = 0
    /// Każde dotknięcie „Nie znam”, także kilka razy przy tej samej karcie.
    private(set) var unknownTaps = 0
    /// Karty, które choć raz były „nieznane”.
    private(set) var repeatedWordIDs: Set<String> = []

    init(words: [Word]) {
        totalCount = words.count
        queue = words
    }

    var currentWord: Word? { queue.first }

    var isFinished: Bool { totalCount > 0 && queue.isEmpty }

    /// Karty „znane” za pierwszym razem.
    var knownFirstTimeCount: Int { totalCount - repeatedWordIDs.count }

    /// „Znasz 2 z 5”.
    var progressText: String { "Znasz \(knownCount) z \(totalCount)" }

    /// Część znanych kart; 0 przy pustej talii.
    var progressValue: Double {
        guard totalCount > 0 else { return 0 }
        return Double(knownCount) / Double(totalCount)
    }

    mutating func markKnown() {
        guard !queue.isEmpty else { return }
        queue.removeFirst()
        knownCount += 1
    }

    mutating func markUnknown() {
        guard !queue.isEmpty else { return }
        let word = queue.removeFirst()
        queue.append(word)
        unknownTaps += 1
        repeatedWordIDs.insert(word.id)
    }
}
