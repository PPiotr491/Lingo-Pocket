import Foundation

/// Liczba różnych angielskich słówek z ukończonych lekcji; powtórka lekcji niczego nie dodaje.
func learnedWordsCount(in categories: [Category], completedIDs: Set<String>) -> Int {
    let words = categories.flatMap(\.lessons).filter { completedIDs.contains($0.id) }.flatMap(\.words)
    return Set(words.map { $0.englishTerm.lowercased() }).count
}

/// Statystyki, z których wynikają odznaki.
struct AchievementStats {
    let streak: Int
    let words: Int
    /// Ukończone lekcje razem z powtórkami, jak kafelek „Lekcje”.
    let lessons: Int
    let hasCompletedCategory: Bool
    let studySeconds: Double
    let flawlessQuizzes: Int
    let flawlessMatchings: Int

    init(streak: Int, lessons: Int, categories: [Category], completedIDs: Set<String>, record: StudyRecord) {
        self.streak = streak
        self.lessons = lessons
        words = learnedWordsCount(in: categories, completedIDs: completedIDs)
        hasCompletedCategory = categories.contains { category in
            !category.lessons.isEmpty && category.lessons.allSatisfy { completedIDs.contains($0.id) }
        }
        studySeconds = record.totalSeconds
        flawlessQuizzes = record.flawlessQuizzes
        flawlessMatchings = record.flawlessMatchings
    }
}

/// Osiągnięcie: nazwa, wygląd i warunek zdobycia. `id` trafia do zapisu, więc nie wolno go zmieniać.
struct Achievement {
    let id: String
    let title: String
    let icon: BadgeIcon
    let isEarned: (AchievementStats) -> Bool

    /// Kolejność jak w Profilu, po cztery w rzędzie.
    static let all: [Achievement] = [
        Achievement(id: "streak3", title: "Seria 3 dni", icon: .image("badge-streak")) { $0.streak >= 3 },
        Achievement(id: "streak7", title: "Seria 7 dni", icon: .image("badge-streak")) { $0.streak >= 7 },
        Achievement(id: "streak30", title: "Seria 30 dni", icon: .image("badge-streak")) { $0.streak >= 30 },
        Achievement(id: "hour", title: "Godzina nauki", icon: .symbol("clock.fill")) { $0.studySeconds >= 3600 },

        Achievement(id: "words10", title: "10 słówek", icon: .image("badge-words")) { $0.words >= 10 },
        Achievement(id: "words25", title: "25 słówek", icon: .image("badge-words")) { $0.words >= 25 },
        Achievement(id: "words50", title: "50 słówek", icon: .image("badge-words")) { $0.words >= 50 },
        Achievement(id: "category", title: "Cała kategoria", icon: .symbol("square.grid.2x2.fill")) { $0.hasCompletedCategory },

        Achievement(id: "firstLesson", title: "Pierwsza lekcja", icon: .symbol("flag.fill")) { $0.lessons >= 1 },
        Achievement(id: "lessons25", title: "25 lekcji", icon: .symbol("list.bullet")) { $0.lessons >= 25 },
        Achievement(id: "quizMaster", title: "Mistrz quizu", icon: .image("badge-quiz")) { $0.flawlessQuizzes >= 1 },
        Achievement(id: "matchingFlawless", title: "Bez pomyłek", icon: .symbol("puzzlepiece.fill")) { $0.flawlessMatchings >= 1 },
    ]

    /// Wszystkie odznaki do sekcji „Odznaki” w Profilu.
    static func badges(earnedIDs: Set<String>) -> [ProfileBadge] {
        all.map { ProfileBadge(id: $0.id, title: $0.title, icon: $0.icon, isEarned: earnedIDs.contains($0.id)) }
    }
}
