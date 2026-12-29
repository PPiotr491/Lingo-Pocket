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
    /// W aplikacji prowadzi do licznika celu dnia i serii (`ProgressManager.completeLesson`).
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

    func reset() {
        completedIDs = []
        defaults.removeObject(forKey: Self.storageKey)
    }
}
