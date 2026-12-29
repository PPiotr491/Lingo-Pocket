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

/// Grafika zdobytej odznaki: obrazek z Assets albo symbol systemowy.
enum BadgeIcon: Equatable {
    case image(String)
    case symbol(String)
}

/// Odznaka w sekcji „Odznaki”; niezdobyta pokazuje kłódkę zamiast grafiki.
struct ProfileBadge: Identifiable, Equatable {
    let id: String
    let title: String
    let icon: BadgeIcon
    let isEarned: Bool
}

/// Podpis pod imieniem; `since` to data pierwszej lekcji, np. „12 października”.
func profileLevelText(since: String?) -> String {
    guard let since else { return "Poziom A1" }
    return "Poziom A1 · uczy się od \(since)"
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
func badgesSummaryText(_ badges: [ProfileBadge]) -> String {
    "Zdobyte: \(badges.filter(\.isEarned).count) z \(badges.count)"
}
