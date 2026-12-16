import SwiftUI

/// Ekran 07 – Profil: seria, statystyki, wykres tygodnia i odznaki.
/// Kafelki czytają `ProgressManager`; wykres i odznaki mają na razie przykładowe dane (`ProfileSampleData`).
struct ProfileView: View {
    let username: String

    @EnvironmentObject private var progressManager: ProgressManager

    private var tiles: [ProfileStat] {
        ProfileStats.tiles(
            streak: progressManager.currentStreak,
            words: progressManager.totalWordsLearned,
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
                WeekChartCard(week: ProfileSampleData.week)
                BadgesSection(badges: ProfileSampleData.badges, total: ProfileSampleData.totalBadges)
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
                Text(ProfileSampleData.levelText)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.lingoTextSecondary)
            }

            Spacer(minLength: 8)

            NavigationLink {
                SettingsView()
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
    let total: Int

    @State private var visible = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Odznaki")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Spacer()
                Text(badgesSummaryText(badges, total: total))
                    .font(.system(size: 15))
                    .foregroundStyle(Color.lingoTextSecondary)
            }

            HStack(alignment: .top, spacing: 8) {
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
        if badge.isEarned, let imageName = badge.imageName {
            Image(imageName)
                .resizable()
                .scaledToFill()
                .clipShape(Circle())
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
}

#Preview("Profil") {
    NavigationStack {
        ProfileView(username: "Ola")
    }
    .environmentObject(ProgressManager())
}

#Preview("Profil – duża czcionka") {
    NavigationStack {
        ProfileView(username: "Ola")
    }
    .environmentObject(ProgressManager())
    .dynamicTypeSize(.xxxLarge)
}
