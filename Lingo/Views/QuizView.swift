import SwiftUI
import AVFoundation

// Modyfikator realizujący efekt "shake"
struct ShakeEffect: GeometryEffect {
    var amount: CGFloat = 10
    var shakesPerUnit = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX:
            amount * sin(animatableData * .pi * CGFloat(shakesPerUnit)),
            y: 0))
    }
}

/// Ekran 06 – Quiz: pytania losowane z puli słów lekcji (`lesson.quiz`).
struct QuizView: View {
    let lesson: Lesson
    /// Wywoływany po „Zakończ lekcję” na podsumowaniu quizu (przekazuje liczbę pomyłek).
    var onComplete: ((Int) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    /// Chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta.
    @State private var hasReportedCompletion = false
    /// Losowanie pytań raz na wizytę – odświeżenie widoku nie tasuje ich od nowa.
    @State private var session: QuizSession
    @State private var shakeTrigger: CGFloat = 0
    @State private var audioPlayer: AVAudioPlayer?
    @State private var isQuizFinished = false

    init(lesson: Lesson, onComplete: ((Int) -> Void)? = nil) {
        self.lesson = lesson
        self.onComplete = onComplete
        _session = State(initialValue: QuizSession(words: lesson.quiz?.words ?? []))
    }

    let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        Group {
            if isQuizFinished {
                summaryView
            } else if let question = session.currentQuestion {
                questionView(question)
            } else {
                emptyStateView
            }
        }
        .background(Color(hex: "F5F7FC").ignoresSafeArea())
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // Na podsumowaniu wyjście tylko przez „Zakończ lekcję”, żeby ukończenie zawsze trafiło do onComplete.
        .navigationBarBackButtonHidden(isQuizFinished)
        .toolbar(.hidden, for: .tabBar)
    }

    private func questionView(_ question: QuizQuestion) -> some View {
        VStack(spacing: 20) {

            // 1. Pasek postępu i licznik poprawnych odpowiedzi
            VStack(spacing: 8) {
                HStack {
                    Text(session.progressText)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text(session.correctText)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(Color(hex: "17794A"))
                }

                ProgressView(value: session.progressValue)
                    .tint(Color(hex: "2F5BEA"))
            }
            .padding(.horizontal)

            // 2. Pytanie główne
            VStack(spacing: 6) {
                Text("Który obrazek to „\(question.answer.word)”?")
                    .font(.title2)
                    .bold()
                    .multilineTextAlignment(.center)

                Text("Dotknij właściwego zdjęcia")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            .padding(.top, 8)

            // 3. Siatka 2x2 ze zdjęciami
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(question.options) { option in
                    let isSelected = session.selectedOptionID == option.id
                    let isCorrect = option.id == question.answer.id

                    ZStack(alignment: .topTrailing) {
                        Image(option.imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 150)
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(borderColor(isCorrect: isCorrect, isSelected: isSelected), lineWidth: isSelected ? 4 : 0)
                            )

                        // Ikona statusu w prawym górnym rogu wybranego kafelka
                        if isSelected {
                            Image(systemName: isCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .font(.title2)
                                .foregroundColor(isCorrect ? Color(hex: "17794A") : Color(hex: "C62828"))
                                .background(Circle().fill(Color.white))
                                .padding(10)
                        }
                    }
                    // Sprężyna przy poprawnej odpowiedzi
                    .scaleEffect(isSelected && isCorrect ? 1.05 : 1.0)
                    // Efekt "shake" przy błędnej odpowiedzi
                    .modifier(ShakeEffect(animatableData: isSelected && !isCorrect ? shakeTrigger : 0))
                    .onTapGesture {
                        handleSelection(option, in: question)
                    }
                    .accessibilityElement()
                    // Polska nazwa opisuje obrazek, a nie zdradza angielskiego słowa z pytania.
                    .accessibilityLabel(option.translation)
                    .accessibilityAddTraits(.isButton)
                }
            }
            .padding(.horizontal)

            Spacer()

            // 4. Baner informacji zwrotnej (wjeżdża od dołu)
            if session.isAnswered {
                feedbackBanner(question)
            }

            // 5. „Dalej” albo, po ostatnim pytaniu, „Zakończ quiz”
            Button(session.isLastQuestion ? "Zakończ quiz" : "Dalej") {
                if session.isLastQuestion {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        isQuizFinished = true
                    }
                } else {
                    // Zerowanie bez animacji: każde pytanie trzęsie się tak samo (0 → 1), a nie coraz szybciej.
                    shakeTrigger = 0
                    session.advance()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
            // PrimaryButtonStyle nie ma wyglądu wyłączonego – przygaszamy przed odpowiedzią.
            .opacity(session.isAnswered ? 1 : 0.4)
            .disabled(!session.isAnswered)
            .padding(.horizontal)
            .padding(.bottom)
        }
    }

    private func feedbackBanner(_ question: QuizQuestion) -> some View {
        let isCorrect = session.isCurrentAnswerCorrect
        return HStack(spacing: 12) {
            Image(systemName: isCorrect ? "checkmark" : "xmark")
                .font(.headline)
                .foregroundColor(isCorrect ? Color(hex: "17794A") : Color(hex: "C62828"))

            VStack(alignment: .leading, spacing: 2) {
                Text(isCorrect ? "Świetnie!" : "Prawie!")
                    .font(.headline)
                    .foregroundColor(isCorrect ? Color(hex: "17794A") : Color(hex: "C62828"))

                Text("\(question.answer.word) = \(question.answer.translation)")
                    .font(.subheadline)
                    .foregroundColor(.primary)
            }
            Spacer()
        }
        .padding()
        .background(isCorrect ? Color(hex: "17794A").opacity(0.12) : Color(hex: "C62828").opacity(0.12))
        .cornerRadius(12)
        .padding(.horizontal)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private var emptyStateView: some View {
        VStack {
            Spacer()
            Text("Ten quiz nie ma jeszcze pytań")
                .font(.system(size: 16))
                .foregroundStyle(Color.lingoTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Podsumowanie

    private var summaryView: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(Color.lingoSuccess)

                Text("Świetna robota!")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.lingoTextPrimary)

                Text("Ukończyłeś lekcję „\(lesson.title)”")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 16) {
                    statBox(title: "Pytania", value: "\(session.questions.count)")
                    statBox(title: "Skuteczność", value: "\(session.accuracyPercent)%")
                    statBox(title: "Pomyłki", value: "\(session.mistakesCount)")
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

            Button("Zakończ lekcję", action: finishQuiz)
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
        }
    }

    private func statBox(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.lingoAccent)
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(Color.lingoAccentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func borderColor(isCorrect: Bool, isSelected: Bool) -> Color {
        guard isSelected else { return .clear }
        return isCorrect ? Color(hex: "17794A") : Color(hex: "C62828")
    }

    private func handleSelection(_ option: QuizWord, in question: QuizQuestion) {
        guard !session.isAnswered else { return }

        if option.id == question.answer.id {
            playDingSound()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                session.select(option)
            }
        } else {
            withAnimation(.easeInOut(duration: 0.4)) {
                session.select(option)
                shakeTrigger += 1
            }
        }
    }

    private func finishQuiz() {
        if !hasReportedCompletion {
            hasReportedCompletion = true
            onComplete?(session.mistakesCount)
        }
        dismiss()
    }

    private func playDingSound() {
        guard let url = Bundle.main.url(forResource: "ding", withExtension: "m4a") else {
            print("Nie znaleziono pliku: ding.m4a")
            return
        }
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: url)
            audioPlayer?.play()
        } catch {
            print("Błąd odtwarzania dźwięku: \(error.localizedDescription)")
        }
    }
}

// Pomocnicze rozszerzenie dla kolorów HEX z dokumentacji
extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var rgbValue: UInt64 = 0
        scanner.scanHexInt64(&rgbValue)
        let r = Double((rgbValue & 0xFF0000) >> 16) / 255.0
        let g = Double((rgbValue & 0x00FF00) >> 8) / 255.0
        let b = Double(rgbValue & 0x0000FF) / 255.0
        self.init(red: r, green: g, blue: b)
    }
}

#Preview {
    NavigationStack {
        if let lesson = ContentViewModel().categories.flatMap(\.lessons).first(where: { $0.type == .quiz }) {
            QuizView(lesson: lesson)
        }
    }
}
