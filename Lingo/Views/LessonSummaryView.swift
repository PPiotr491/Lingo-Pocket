import SwiftUI

/// Jedna statystyka na ekranie podsumowania lekcji, np. „Słówka: 5”.
struct LessonStat: Identifiable, Equatable {
    let title: String
    let value: String
    var id: String { title }
}

/// Wspólne podsumowanie na koniec lekcji (dopasowanie, fiszki).
/// Zgłoszenie ukończenia i zamknięcie ekranu robi wywołujący w `onFinish`.
struct LessonSummaryView: View {
    let lessonTitle: String
    let stats: [LessonStat]
    let onFinish: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.lingoSuccess)

                Text("Świetna robota!")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.lingoTextPrimary)

                Text("Ukończyłeś lekcję „\(lessonTitle)”")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 16) {
                    ForEach(stats) { stat in
                        statBox(stat)
                    }
                }
                .padding(.top, 8)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .background(Color.lingoSurface)
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .lingoCardShadow()
            .padding(.horizontal, 16)

            Spacer()

            Button("Zakończ lekcję", action: onFinish)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
    }

    private func statBox(_ stat: LessonStat) -> some View {
        VStack(spacing: 4) {
            Text(stat.value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.lingoAccent)
            Text(stat.title)
                .font(.system(size: 13))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.lingoAccentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    LessonSummaryView(
        lessonTitle: "Na targu",
        stats: [
            LessonStat(title: "Słówka", value: "3"),
            LessonStat(title: "Skuteczność", value: "75%"),
            LessonStat(title: "Pomyłki", value: "1"),
        ]
    ) {}
    .background(Color.lingoBackground)
}
