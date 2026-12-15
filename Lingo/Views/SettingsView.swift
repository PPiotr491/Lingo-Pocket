import SwiftUI

/// Ekran ustawień aplikacji (cel dzienny, preferencje nauki, reset postępu).
struct SettingsView: View {
    /// Opcjonalne callbacki do podpięcia metod z `ProgressManager` / `LessonProgressStore` po mergu.
    var onDailyGoalChanged: ((Int) -> Void)? = nil
    var onResetProgress: (() -> Void)? = nil

    @AppStorage("dailyGoalLessons") private var dailyGoalLessons: Int = 3
    @AppStorage("soundEffectsEnabled") private var soundEffectsEnabled: Bool = true
    @AppStorage("autoPlayFlashcardAudio") private var autoPlayFlashcardAudio: Bool = false
    @AppStorage("showTranscription") private var showTranscription: Bool = true

    @State private var showResetConfirmation = false
    @State private var didResetProgress = false

    private let goalOptions: [(count: Int, title: String, subtitle: String)] = [
        (1, "1 lekcja", "Na rozgrzewkę · ok. 3 min dziennie"),
        (2, "2 lekcje", "Regularnie · ok. 6 min dziennie"),
        (3, "3 lekcje", "Zrównoważony · ok. 10 min dziennie"),
        (5, "5 lekcji", "Intensywny · ok. 15 min dziennie")
    ]

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                dailyGoalSection
                preferencesSection
                progressSection
                aboutSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle("Ustawienia")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Zresetować postęp nauki?", isPresented: $showResetConfirmation) {
            Button("Anuluj", role: .cancel) {}
            Button("Resetuj", role: .destructive) {
                performReset()
            }
        } message: {
            Text("Wyzeruje to ukończone lekcje, nauczone słówka oraz aktualną serię dni (streak). Tej operacji nie można cofnąć.")
        }
    }

    // MARK: - Sekcje

    private var dailyGoalSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "Cel na dziś", subtitle: "Wybierz, ile lekcji dziennie utrzyma Twój streak")

            VStack(spacing: 10) {
                ForEach(goalOptions, id: \.count) { option in
                    let isSelected = dailyGoalLessons == option.count

                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            dailyGoalLessons = option.count
                        }
                        onDailyGoalChanged?(option.count)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.title)
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(Color.lingoTextPrimary)

                                Text(option.subtitle)
                                    .font(.system(size: 13))
                                    .foregroundStyle(Color.lingoTextSecondary)
                            }

                            Spacer()

                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundStyle(isSelected ? Color.lingoAccent : Color.lingoTextSecondary.opacity(0.4))
                        }
                        .padding(14)
                        .background(isSelected ? Color.lingoAccentSoft.opacity(0.6) : Color.lingoSurface)
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(isSelected ? Color.lingoAccent : Color.clear, lineWidth: 1.5)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(14)
            .background(Color.lingoSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .lingoCardShadow()
        }
    }

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "Nauka i dźwięk")

            VStack(spacing: 0) {
                Toggle(isOn: $soundEffectsEnabled) {
                    settingRowLabel(
                        icon: "speaker.wave.2.fill",
                        title: "Efekty dźwiękowe",
                        subtitle: "Dźwięki poprawnych odpowiedzi w quizie i dopasowaniach"
                    )
                }
                .tint(Color.lingoAccent)
                .padding(14)

                Divider()
                    .padding(.leading, 54)

                Toggle(isOn: $autoPlayFlashcardAudio) {
                    settingRowLabel(
                        icon: "play.circle.fill",
                        title: "Automatyczna wymowa",
                        subtitle: "Odtwarzaj lektora od razu po otwarciu fiszki"
                    )
                }
                .tint(Color.lingoAccent)
                .padding(14)

                Divider()
                    .padding(.leading, 54)

                Toggle(isOn: $showTranscription) {
                    settingRowLabel(
                        icon: "textformat.abc",
                        title: "Transkrypcja fonetyczna",
                        subtitle: "Pokazuj zapis wymowy pod angielskim słówkiem"
                    )
                }
                .tint(Color.lingoAccent)
                .padding(14)
            }
            .background(Color.lingoSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .lingoCardShadow()
        }
    }

    private var progressSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "Postęp")

            VStack(spacing: 0) {
                Button {
                    showResetConfirmation = true
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.red)
                            .frame(width: 32, height: 32)
                            .background(Color.red.opacity(0.12))
                            .clipShape(RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text(didResetProgress ? "Postęp został zresetowany" : "Resetuj postęp nauki")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(Color.red)

                            Text("Wyzeruj ukończone lekcje i serię dni")
                                .font(.system(size: 13))
                                .foregroundStyle(Color.lingoTextSecondary)
                        }

                        Spacer()
                    }
                    .padding(14)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .background(Color.lingoSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .lingoCardShadow()
        }
    }

    private var aboutSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader(title: "O aplikacji")

            VStack(spacing: 0) {
                infoRow(title: "Aplikacja", value: "Lingo Pocket")
                Divider().padding(.leading, 14)
                infoRow(title: "Kurs", value: "Angielski (A1–A2)")
                Divider().padding(.leading, 14)
                infoRow(title: "Wersja", value: appVersion)
            }
            .background(Color.lingoSurface)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .lingoCardShadow()
        }
    }

    // MARK: - Elementy pomocnicze

    private func sectionHeader(title: String, subtitle: String? = nil) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Color.lingoTextPrimary)

            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.lingoTextSecondary)
            }
        }
    }

    private func settingRowLabel(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Color.lingoAccent)
                .frame(width: 32, height: 32)
                .background(Color.lingoAccentSoft)
                .clipShape(RoundedRectangle(cornerRadius: 8))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(Color.lingoTextPrimary)

                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.lingoTextSecondary)
            }
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 15))
                .foregroundStyle(Color.lingoTextPrimary)
            Spacer()
            Text(value)
                .font(.system(size: 15))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private func performReset() {
        onResetProgress?()
        withAnimation {
            didResetProgress = true
        }
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
