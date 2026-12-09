import Foundation
import Observation

/// Pamięta, które lekcje zostały ukończone (zapis w UserDefaults).
/// Ekrany lekcji zgłaszają ukończenie przez `markCompleted`; lista lekcji tylko czyta stan.
@Observable
final class LessonProgressStore {
    private static let storageKey = "completedLessonIDs"

    @ObservationIgnored private let defaults: UserDefaults

    private(set) var completedIDs: Set<String>

    /// Wywoływany przy każdym `markCompleted` (także przy powtórce lekcji).
    /// Ustawiany przez `reportCompletions(to:)` – w aplikacji prowadzi do `ProgressManager.completeLesson`.
    @ObservationIgnored var onCompleted: ((Lesson) -> Void)?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        completedIDs = Set(defaults.stringArray(forKey: Self.storageKey) ?? [])
    }

    func isCompleted(_ lesson: Lesson) -> Bool {
        completedIDs.contains(lesson.id)
    }

    func markCompleted(_ lesson: Lesson) {
        if completedIDs.insert(lesson.id).inserted {
            defaults.set(completedIDs.sorted(), forKey: Self.storageKey)
        }
        onCompleted?(lesson)
    }

    /// Przekazuje każde ukończenie (także powtórkę) dalej jako liczbę słówek lekcji,
    /// np. do licznika celu dnia i serii. Kolejne wywołanie zastępuje poprzedniego odbiorcę.
    func reportCompletions(to completeLesson: @escaping (_ wordsCount: Int) -> Void) {
        onCompleted = { completeLesson($0.words.count) }
    }
}
