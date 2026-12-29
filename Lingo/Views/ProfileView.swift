import SwiftUI

/// Ekran 07 – Profil: seria, statystyki, wykres tygodnia i odznaki.
/// Tylko czyta: seria i lekcje z `ProgressManager`, słówka z ukończonych lekcji, wykres i odznaki ze `StudyStatsStore`.
struct ProfileView: View {
    let username: String
    let categories: [Category]

    @EnvironmentObject private var progressManager: ProgressManager
    @Environment(LessonProgressStore.self) private var progressStore
    @Environment(StudyStatsStore.self) private var statsStore

    private var tiles: [ProfileStat] {
        ProfileStats.tiles(
            streak: progressManager.currentStreak,
            words: learnedWordsCount(in: categories, completedIDs: progressStore.completedIDs),
            lessons: progressManager.totalLessonsCompleted
        )
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                HStack(spacing: 12) {
                    ForEach(tiles, id: \.label) { StatTile(stat: $0) }
                }
                WeekChartCard(week: statsStore.lastWeek())
                BadgesSection(badges: Achievement.badges(earnedIDs: statsStore.record.earnedBadgeIDs))
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle("Profil")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            Image("profile-avatar")
                .resizable()
                .scaledToFill()
                .frame(width: 72, height: 72)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.lingoAccentSoft, lineWidth: 4))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(username)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Text(profileLevelText(since: statsStore.learningSinceText()))
                    .font(.system(size: 15))
                    .foregroundStyle(Color.lingoTextSecondary)
            }

            Spacer(minLength: 8)

            NavigationLink {
                SettingsView {
                    progressManager.resetProgress()
                    progressStore.reset()
                    statsStore.reset()
                }
            } label: {
                Image(systemName: "gearshape")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                    .frame(width: 44, height: 44)
                    .background(Color.lingoSurface, in: Circle())
                    .lingoCardShadow()
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Ustawienia")
        }
    }
}

/// Kafelek statystyki: ikona, wartość, podpis.
private struct StatTile: View {
    let stat: ProfileStat

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: stat.systemImage)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(stat.label == "Seria" ? Color.lingoWarningText : Color.lingoAccent)
                .accessibilityHidden(true)
            Text(stat.value)
                .font(.system(size: 24, weight: .bold))
                .foregroundStyle(Color.lingoTextPrimary)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(stat.label)
                .font(.system(size: 13))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .padding(.vertical, 16)
        .padding(.horizontal, 8)
        .frame(maxWidth: .infinity)
        .background(Color.lingoSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .lingoCardShadow()
        .accessibilityElement(children: .combine)
    }
}

/// Karta „Ostatnie 7 dni”: słupki rosną od zera kaskadowo.
private struct WeekChartCard: View {
    let week: [DailyStudy]

    @State private var barsVisible = false
    private let maxBarHeight: CGFloat = 72

    var body: some View {
        let ratios = barRatios(week)

        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Ostatnie 7 dni")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Spacer()
                Text(studyMinutesText(week))
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.lingoAccent)
            }

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(Array(week.enumerated()), id: \.element.id) { index, day in
                    VStack(spacing: 8) {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.lingoAccent)
                            .frame(height: barsVisible ? maxBarHeight * ratios[index] : 0)
                            .frame(height: maxBarHeight, alignment: .bottom)
                            .animation(.easeOut(duration: 0.6).delay(Double(index) * 0.05), value: barsVisible)
                        Text(day.day)
                            .font(.system(size: 13))
                            .foregroundStyle(Color.lingoTextSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.lingoSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .lingoCardShadow()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Ostatnie 7 dni, \(studyMinutesText(week))")
        .onAppear { barsVisible = true }
    }
}

/// Sekcja „Odznaki”: zdobyte z obrazkiem, zablokowane z kłódką; pojawiają się ze sprężyną.
private struct BadgesSection: View {
    let badges: [ProfileBadge]

    @State private var visible = false
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: 4)

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Odznaki")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Spacer()
                Text(badgesSummaryText(badges))
                    .font(.system(size: 15))
                    .foregroundStyle(Color.lingoTextSecondary)
            }

            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(badges.enumerated()), id: \.element.id) { index, badge in
                    VStack(spacing: 8) {
                        badgeIcon(badge)
                            .frame(width: 68, height: 68)
                            .scaleEffect(visible ? 1 : 0.4)
                            .opacity(visible ? 1 : 0)
                            .animation(
                                .spring(response: 0.4, dampingFraction: 0.55).delay(Double(index) * 0.05),
                                value: visible
                            )
                        Text(badge.title)
                            .font(.system(size: 13))
                            .foregroundStyle(badge.isEarned ? Color.lingoTextPrimary : Color.lingoTextSecondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(badge.isEarned ? badge.title : "\(badge.title), zablokowana")
                }
            }
        }
        .onAppear { visible = true }
    }

    @ViewBuilder
    private func badgeIcon(_ badge: ProfileBadge) -> some View {
        if badge.isEarned {
            earnedIcon(badge.icon)
                .background(Color.lingoSurface, in: Circle())
                .lingoCardShadow()
        } else {
            Image(systemName: "lock")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Color.lingoTextSecondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.lingoTextSecondary.opacity(0.12), in: Circle())
        }
    }

    @ViewBuilder
    private func earnedIcon(_ icon: BadgeIcon) -> some View {
        switch icon {
        case .image(let name):
            Image(name)
                .resizable()
                .scaledToFill()
                .clipShape(Circle())
        case .symbol(let name):
            // Medalion na białym kole, jak na obrazkach odznak.
            Image(systemName: name)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Color.lingoWarningSoft)
                .frame(width: 40, height: 40)
                .background(Color.lingoAccent, in: Circle())
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

/// Profil do podglądów: osobny UserDefaults, trochę nauki i kilka odznak.
private struct ProfilePreview: View {
    @State private var progressStore: LessonProgressStore
    @State private var statsStore: StudyStatsStore

    init() {
        let defaults = UserDefaults(suiteName: "profile-preview")!
        defaults.removePersistentDomain(forName: "profile-preview")
        _progressStore = State(initialValue: LessonProgressStore(defaults: defaults))

        let stats = StudyStatsStore(defaults: defaults)
        for (daysAgo, minutes) in [4, 7, 5, 10, 0, 12, 10].enumerated() {
            let end = Date().addingTimeInterval(Double(-daysAgo) * 86_400)
            stats.startStudying(at: end.addingTimeInterval(Double(-minutes) * 60))
            stats.stopStudying(at: end)
        }
        stats.recordCompletion(.quiz(mistakes: 0))
        stats.refreshBadges(AchievementStats(
            streak: 7, lessons: 14, categories: [], completedIDs: [], record: stats.record
        ))
        _statsStore = State(initialValue: stats)
    }

    var body: some View {
        NavigationStack {
            ProfileView(username: "Ola", categories: ContentViewModel().categories)
        }
        .environmentObject(ProgressManager())
        .environment(progressStore)
        .environment(statsStore)
    }
}

#Preview("Profil") {
    ProfilePreview()
}

#Preview("Profil – duża czcionka") {
    ProfilePreview()
        .dynamicTypeSize(.xxxLarge)
}
