import Foundation

/// Jeden kafelek statystyk na ekranie Profil.
struct ProfileStat: Equatable {
    let value: String
    let label: String
    let systemImage: String
}

enum ProfileStats {
    /// Kafelki w kolejności z makiety: Seria, Słówka, Lekcje.
    static func tiles(streak: Int, words: Int, lessons: Int) -> [ProfileStat] {
        [
            ProfileStat(
                value: "\(streak) " + polishPlural(streak, one: "dzień", few: "dni", many: "dni"),
                label: "Seria",
                systemImage: "flame.fill"
            ),
            ProfileStat(value: "\(words)", label: "Słówka", systemImage: "square.on.square"),
            ProfileStat(value: "\(lessons)", label: "Lekcje", systemImage: "list.bullet"),
        ]
    }
}

/// Minuty nauki w jednym dniu tygodnia (słupek wykresu).
struct DailyStudy: Identifiable, Equatable {
    let day: String
    let minutes: Int
    var id: String { day }
}

/// Odznaka w sekcji „Odznaki”; zablokowana nie ma obrazka (kłódka).
struct ProfileBadge: Identifiable, Equatable {
    let id: String
    let title: String
    let imageName: String?
    let isEarned: Bool
}

/// Przykładowe dane z makiety – jedyne miejsce do podmiany, gdy powstaną
/// „Zbieranie statystyk” (wykres) i „Osiągnięcia” (odznaki); patrz notatki w README.
enum ProfileSampleData {
    static let levelText = "Poziom A1 · uczy się od 12 października"

    static let week: [DailyStudy] = [
        DailyStudy(day: "Pn", minutes: 4),
        DailyStudy(day: "Wt", minutes: 7),
        DailyStudy(day: "Śr", minutes: 5),
        DailyStudy(day: "Cz", minutes: 10),
        DailyStudy(day: "Pt", minutes: 4),
        DailyStudy(day: "So", minutes: 12),
        DailyStudy(day: "Nd", minutes: 10),
    ]

    static let badges: [ProfileBadge] = [
        ProfileBadge(id: "streak7", title: "Seria 7 dni", imageName: "badge-streak", isEarned: true),
        ProfileBadge(id: "words100", title: "100 słówek", imageName: "badge-words", isEarned: true),
        ProfileBadge(id: "quizMaster", title: "Mistrz quizu", imageName: "badge-quiz", isEarned: true),
        ProfileBadge(id: "streak30", title: "Seria 30 dni", imageName: nil, isEarned: false),
    ]

    static let totalBadges = 12
}

/// Suma minut tygodnia, np. „52 min nauki”.
func studyMinutesText(_ week: [DailyStudy]) -> String {
    "\(week.reduce(0) { $0 + $1.minutes }) min nauki"
}

/// Wysokość słupków względem najdłuższego dnia (0…1); same zera → same 0.
func barRatios(_ week: [DailyStudy]) -> [Double] {
    guard let maxMinutes = week.map(\.minutes).max(), maxMinutes > 0 else {
        return week.map { _ in 0 }
    }
    return week.map { Double($0.minutes) / Double(maxMinutes) }
}

/// „Zdobyte: X z N”.
func badgesSummaryText(_ badges: [ProfileBadge], total: Int) -> String {
    "Zdobyte: \(badges.filter(\.isEarned).count) z \(total)"
}
