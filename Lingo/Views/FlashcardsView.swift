import SwiftUI
import AVFoundation

/// Ekran 04 – Fiszki: talia wszystkich słówek lekcji, na końcu podsumowanie.
struct FlashcardsView: View {
    let lesson: Lesson
    /// Wywoływany przy ukończeniu lekcji; zapis postępu podpina `ContentView`.
    var onComplete: (() -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    /// Chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta.
    @State private var hasReportedCompletion = false
    /// Talia tworzona raz na wizytę.
    @State private var deck: FlashcardDeck

    @State private var isFlipped = false
    @State private var audioPlayer: AVAudioPlayer?

    init(lesson: Lesson, onComplete: (() -> Void)? = nil) {
        self.lesson = lesson
        self.onComplete = onComplete
        _deck = State(initialValue: FlashcardDeck(words: lesson.words))
    }

    var body: some View {
        VStack(spacing: 30) {
            if deck.isFinished {
                LessonSummaryView(
                    lessonTitle: lesson.title,
                    stats: [
                        LessonStat(title: "Słówka", value: "\(deck.totalCount)"),
                        LessonStat(title: "Od razu", value: "\(deck.knownFirstTimeCount)"),
                        LessonStat(title: "Nie znam", value: "\(deck.unknownTaps)"),
                    ]
                ) {
                    if !hasReportedCompletion {
                        hasReportedCompletion = true
                        onComplete?()
                    }
                    dismiss()
                }
            } else if let word = deck.currentWord {
                progressHeader
                card(for: word)
                audioButton
                Spacer()
                answerButtons
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // Na podsumowaniu wyjście tylko przez „Zakończ lekcję”, żeby ukończenie zawsze trafiło do onComplete.
        .navigationBarBackButtonHidden(deck.isFinished)
    }

    // 1. Postęp talii
    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text(deck.progressText)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.lingoTextSecondary)
                Spacer()
            }

            ProgressView(value: deck.progressValue)
                .tint(Color.lingoAccent)
        }
        .padding(.horizontal, 16)
    }

    // 2. Interaktywna karta z animacją 3D
    private func card(for word: Word) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.white)
                .shadow(color: Color.lingoCardShadow.opacity(0.8), radius: 10, x: 0, y: 5)

            if isFlipped {
                Text(word.translation)
                    .font(.largeTitle)
                    .bold()
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else {
                VStack {
                    Image(word.imageName)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .padding()

                    Text(word.englishTerm)
                        .font(.largeTitle)
                        .bold()

                    Text(word.transcription)
                        .foregroundColor(.gray)

                    Spacer()

                    Text("↻ Dotknij, aby obrócić i zobaczyć tłumaczenie")
                        .font(.caption)
                        .foregroundColor(.gray)
                        .padding(.bottom)
                }
            }
        }
        .frame(height: 400)
        .padding(.horizontal, 20)
        .rotation3DEffect(
            .degrees(isFlipped ? 180 : 0),
            axis: (x: 0.0, y: 1.0, z: 0.0)
        )
        .onTapGesture {
            withAnimation(.easeInOut(duration: 0.4)) {
                isFlipped.toggle()
            }
        }
    }

    // 3. Odtwarzacz audio
    private var audioButton: some View {
        Button(action: playAudio) {
            Image(systemName: "play.circle.fill")
                .resizable()
                .frame(width: 50, height: 50)
                .foregroundStyle(Color.lingoAccent)
        }
    }

    // 4. Dolne przyciski
    private var answerButtons: some View {
        HStack(spacing: 20) {
            Button("Nie znam") {
                showNextCard { deck.markUnknown() }
            }
            .buttonStyle(SecondaryButtonStyle())

            Button("Znam") {
                showNextCard { deck.markKnown() }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
        .padding(.horizontal)
        .padding(.bottom)
    }

    /// Zmienia kartę i odwraca ją na przód bez animacji obrotu.
    private func showNextCard(_ change: () -> Void) {
        change()
        isFlipped = false
    }

    private func playAudio() {
        guard let word = deck.currentWord else { return }
        guard let url = Bundle.main.url(forResource: word.audioName, withExtension: "m4a") else {
            print("Nie znaleziono pliku: \(word.audioName).m4a")
            return
        }

        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
        } catch {
            print("Błąd odtwarzania audio: \(error.localizedDescription)")
        }
    }
}

#Preview {
    NavigationStack {
        if let lesson = ContentViewModel().categories.first?.lessons.first {
            FlashcardsView(lesson: lesson)
        }
    }
}
