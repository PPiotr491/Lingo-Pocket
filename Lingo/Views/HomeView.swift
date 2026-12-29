import SwiftUI

/// Ekran główny aplikacji (po onboardingu).
struct HomeView: View {
    @EnvironmentObject var progressManager: ProgressManager
    
    var username: String = "Ola"
    var categories: [Category]
    
    @State private var animatedProgress: Double = 0
    @State private var isFlamePulsing = false

    private let gridColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                dailyGoalCard
                categoriesSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationBarBackButtonHidden(true)
        .onAppear {
            progressManager.refreshDailyState()
            isFlamePulsing = true
            withAnimation(.easeOut(duration: 0.5)) {
                animatedProgress = progressManager.progressRatio
            }
        }
        .onChange(of: progressManager.progressRatio) { _, newValue in
            withAnimation(.easeOut(duration: 0.5)) {
                animatedProgress = newValue
            }
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            // Awatar otwiera ekran Profil.
            NavigationLink(value: ContentView.Route.profile(username: username)) {
                Image("profile-avatar")
                    .resizable()
                    .scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Profil")

            VStack(alignment: .leading, spacing: 4) {
                Text("Cześć, **\(username)!**")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Text("Kontynuuj naukę angielskiego")
                    .font(.system(size: 17))
                    .foregroundStyle(Color.lingoTextSecondary)
            }

            Spacer(minLength: 8)

            streakBadge
        }
    }

    /// Pigułka „Seria dni”: płomień + dynamiczny licznik z ProgressManagera.
    private var streakBadge: some View {
        HStack(spacing: 8) {
            Image("icon-flame")
                .resizable()
                .scaledToFit()
                .frame(width: 8.67, height: 13)
                .frame(width: 20, height: 20)
                .scaleEffect(isFlamePulsing ? 1.1 : 1.0)
                .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: isFlamePulsing)
                .accessibilityHidden(true)
            
            Text("\(progressManager.currentStreak) dni")
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.lingoWarningText)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Color.lingoWarningSoft, in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Seria: \(progressManager.currentStreak) dni")
    }

    /// Karta „Cel na dziś” zastępująca dawną „Dzisiejszą lekcję”.
    private var dailyGoalCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Cel na dziś")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)

                Spacer()

                // Kliknięcie pozwala szybko zmienić dzienny cel (2, 3, 5 lub 7 lekcji)
                Menu {
                    ForEach([2, 3, 5, 7], id: \.self) { goal in
                        Button("\(goal) \(goal < 5 ? "lekcje" : "lekcji") dziennie") {
                            progressManager.updateDailyGoal(goal)
                        }
                    }
                } label: {
                    Text("\(progressManager.lessonsCompletedToday) z \(progressManager.dailyGoal) lekcji")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Color.lingoAccent)
                }
            }

            // Pasek postępu
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.lingoAccentSoft)
                        .frame(height: 8)

                    Capsule()
                        .fill(Color.lingoAccent)
                        .frame(width: geometry.size.width * animatedProgress, height: 8)
                }
            }
            .frame(height: 8)

            Text(progressManager.statusMessage)
                .font(.system(size: 13))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.lingoSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .lingoCardShadow()
    }

    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Kategorie")
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(Color.lingoTextPrimary)

            LazyVGrid(columns: gridColumns, spacing: 16) {
                ForEach(categories) { category in
                    NavigationLink(value: ContentView.Route.lessons(category)) {
                        CategoryTile(category: category)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

/// Kafelek kategorii: zdjęcie + nazwa + liczba lekcji.
struct CategoryTile: View {
    let category: Category

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .frame(height: 112)
                .overlay(
                    Image(category.imageName)
                        .resizable()
                        .scaledToFill()
                )
                .clipped()
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(category.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Text(category.lessonCountText)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.lingoTextSecondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.lingoSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .lingoCardShadow()
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

#Preview {
    NavigationStack {
        HomeView(categories: ContentViewModel().categories)
            .environmentObject(ProgressManager())
            .navigationDestination(for: ContentView.Route.self) { route in
                switch route {
                case .lessons(let category):
                    LessonListView(category: category)
                case .profile(let username):
                    ProfileView(username: username, categories: ContentViewModel().categories)
                default:
                    EmptyView()
                }
            }
    }
    .environment(LessonProgressStore())
    .environment(StudyStatsStore())
}
