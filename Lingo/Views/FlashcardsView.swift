import SwiftUI
import AVFoundation

struct FlashcardsView: View {
    @Environment(\.dismiss) private var dismiss
    /// Chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta.
    @State private var hasReportedCompletion = false

    @AppStorage("autoPlayFlashcardAudio") private var autoPlayFlashcardAudio: Bool = false
    @AppStorage("showTranscription") private var showTranscription: Bool = true

    private let lessonTitle: String
    private let initialWords: [Word]
    var onComplete: (() -> Void)?

    @State private var sessionWords: [Word]
    @State private var currentIndex = 0
    @State private var isFlipped = false
    @State private var currentCardMarkedUnknown = false
    @State private var unknownWordIDs: Set<String> = []
    @State private var isLessonFinished = false
    @State private var audioPlayer: AVAudioPlayer?

    /// Inicjalizator dla pełnej lekcji (cała talia `lesson.words`).
    init(lesson: Lesson, onComplete: (() -> Void)? = nil) {
        self.lessonTitle = lesson.title
        self.initialWords = lesson.words
        self.onComplete = onComplete
        _sessionWords = State(initialValue: lesson.words)
    }

    /// Inicjalizator wstecznie kompatybilny dla pojedynczego słówka i podglądów.
    init(currentWord: Word, onComplete: (() -> Void)? = nil) {
        self.lessonTitle = "Fiszki"
        self.initialWords = [currentWord]
        self.onComplete = onComplete
        _sessionWords = State(initialValue: [currentWord])
    }

    private var currentWord: Word? {
        sessionWords.indices.contains(currentIndex) ? sessionWords[currentIndex] : nil
    }

    private var isLastCard: Bool {
        currentIndex + 1 >= sessionWords.count
    }

    private var progressRatio: Double {
        guard !sessionWords.isEmpty else { return 0 }
        if isLessonFinished { return 1.0 }
        return Double(currentIndex) / Double(sessionWords.count)
    }

    var body: some View {
        VStack(spacing: 24) {
            if isLessonFinished {
                summaryView
            } else if let word = currentWord {
                topProgressBar
                flashcardView(for: word)
                audioButton(for: word)
                Spacer()
                bottomActionButtons(for: word)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle(lessonTitle)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if autoPlayFlashcardAudio, let word = currentWord {
                playAudio(for: word)
            }
        }
    }

    // MARK: - Górny pasek postępu

    private var topProgressBar: some View {
        VStack(spacing: 8) {
            HStack {
                Text(lessonTitle)
                    .font(.headline)
                    .foregroundStyle(Color.lingoTextPrimary)

                Spacer()

                Text("\(currentIndex + 1) z \(sessionWords.count)")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.lingoAccent)
            }

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.lingoAccentSoft)
                        .frame(height: 6)

                    Capsule()
                        .fill(Color.lingoAccent)
                        .frame(width: proxy.size.width * progressRatio, height: 6)
                        .animation(.easeOut(duration: 0.3), value: progressRatio)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    // MARK: - Interaktywna karta z animacją 3D

    private func flashcardView(for word: Word) -> some View {
        let hasImage = !word.imageName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let hasTranscription = showTranscription && !word.transcription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        return ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color.lingoSurface)
                .shadow(color: Color.lingoCardShadow.opacity(0.8), radius: 10, x: 0, y: 5)

            if isFlipped {
                VStack(spacing: 12) {
                    Spacer()

                    Text(word.translation)
                        .font(hasImage ? .largeTitle.bold() : .title2.bold())
                        .foregroundStyle(Color.lingoTextPrimary)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 24)

                    Spacer()

                    Text("↻ Dotknij, aby wrócić do wersji angielskiej")
                        .font(.caption)
                        .foregroundStyle(Color.lingoTextSecondary)
                        .padding(.bottom)
                }
                .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
            } else if hasImage {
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
                        .foregroundStyle(Color.lingoTextPrimary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 16)

                    if hasTranscription {
                        Text(word.transcription)
                            .foregroundStyle(Color.lingoTextSecondary)
                    }

                    Spacer()

                    Text("↻ Dotknij, aby obrócić i zobaczyć tłumaczenie")
                        .font(.caption)
                        .foregroundStyle(Color.lingoTextSecondary)
                        .padding(.bottom)
                }
            } else {
                // Fiszka z całym zdaniem (bez obrazu)
                VStack(spacing: 14) {
                    HStack(spacing: 6) {
                        Image(systemName: "text.bubble.fill")
                            .font(.caption)
                        Text("Zdanie")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(Color.lingoAccent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.lingoAccentSoft)
                    .clipShape(Capsule())
                    .padding(.top, 20)

                    Spacer()

                    Text(word.englishTerm)
                        .font(.title2.bold())
                        .foregroundStyle(Color.lingoTextPrimary)
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.75)
                        .padding(.horizontal, 24)

                    if hasTranscription {
                        Text(word.transcription)
                            .font(.subheadline)
                            .foregroundStyle(Color.lingoTextSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 24)
                    }

                    Spacer()

                    Text("↻ Dotknij, aby obrócić i zobaczyć tłumaczenie")
                        .font(.caption)
                        .foregroundStyle(Color.lingoTextSecondary)
                        .padding(.bottom)
                }
            }
        }
        .frame(height: 400)
        .padding(.horizontal, 20)
        .id(word.id)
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

    private func audioButton(for word: Word) -> some View {
        Button {
            playAudio(for: word)
        } label: {
            Image(systemName: "play.circle.fill")
                .resizable()
                .frame(width: 50, height: 50)
                .foregroundStyle(Color.lingoAccent)
        }
        .accessibilityLabel("Odtwórz wymowę")
    }

    private func bottomActionButtons(for word: Word) -> some View {
        HStack(spacing: 16) {
            Button {
                handleDontKnowTap(for: word)
            } label: {
                Text(currentCardMarkedUnknown && isFlipped ? (isLastCard ? "Podsumowanie" : "Następna") : "Nie znam")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(currentCardMarkedUnknown ? Color.lingoWarningSoft : Color.lingoAccentSoft)
                    .foregroundStyle(currentCardMarkedUnknown ? Color.lingoWarningText : Color.lingoAccent)
                    .cornerRadius(12)
            }

            Button {
                handleKnowTap(for: word)
            } label: {
                Text("Znam")
                    .fontWeight(.semibold)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.lingoAccent)
                    .foregroundStyle(.white)
                    .cornerRadius(12)
            }
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 16)
    }

    // MARK: - Logika przechodzenia między fiszkami

    private func handleDontKnowTap(for word: Word) {
        unknownWordIDs.insert(word.id)
        currentCardMarkedUnknown = true

        if !isFlipped {
            // 1. kliknięcie: odwróć kartę i odtwórz wymowę
            withAnimation(.easeInOut(duration: 0.4)) {
                isFlipped = true
            }
            playAudio(for: word)
        } else {
            // 2. kliknięcie: przejdź do kolejnej fiszki (lub podsumowania po ostatniej)
            advanceToNextCard()
        }
    }

    private func handleKnowTap(for word: Word) {
        unknownWordIDs.remove(word.id)
        advanceToNextCard()
    }

    private func advanceToNextCard() {
        isFlipped = false
        currentCardMarkedUnknown = false

        if currentIndex + 1 < sessionWords.count {
            withAnimation(.easeInOut(duration: 0.25)) {
                currentIndex += 1
            }
            if autoPlayFlashcardAudio, let nextWord = currentWord {
                playAudio(for: nextWord)
            }
        } else {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                isLessonFinished = true
            }
        }
    }

    private func retryUnknownWords() {
        let wordsToRetry = initialWords.filter { unknownWordIDs.contains($0.id) }
        guard !wordsToRetry.isEmpty else { return }

        sessionWords = wordsToRetry
        currentIndex = 0
        isFlipped = false
        currentCardMarkedUnknown = false

        withAnimation(.easeInOut(duration: 0.25)) {
            isLessonFinished = false
        }
        if autoPlayFlashcardAudio, let firstWord = sessionWords.first {
            playAudio(for: firstWord)
        }
    }

    // MARK: - Podsumowanie całej lekcji

    private var summaryView: some View {
        let knownCount = max(0, initialWords.count - unknownWordIDs.count)
        let unknownCount = unknownWordIDs.count

        return ScrollView {
            VStack(spacing: 24) {
                VStack(spacing: 16) {
                    Image(systemName: unknownCount == 0 ? "checkmark.seal.fill" : "arrow.clockwise.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(unknownCount == 0 ? Color.lingoSuccess : Color.lingoWarningText)

                    Text(unknownCount == 0 ? "Świetna robota!" : "Sesja ukończona!")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(Color.lingoTextPrimary)

                    Text("Przerobiłeś \(initialWords.count) fiszek w lekcji „\(lessonTitle)”")
                        .font(.system(size: 16))
                        .foregroundStyle(Color.lingoTextSecondary)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 12) {
                        statBox(title: "Opanowane", value: "\(knownCount)")
                        statBox(title: "Do powtórki", value: "\(unknownCount)", isWarning: unknownCount > 0)
                    }
                    .padding(.top, 4)

                    // Lista wszystkich fiszek z lekcji
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Słówka w tej lekcji")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.lingoTextPrimary)

                        ForEach(initialWords) { word in
                            let needsReview = unknownWordIDs.contains(word.id)
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 2) {
                                    HStack(spacing: 6) {
                                        Text(word.englishTerm)
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(Color.lingoTextPrimary)

                                        Text(needsReview ? "Powtórka" : "Znam")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(needsReview ? Color.lingoWarningText : Color.lingoSuccess)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(needsReview ? Color.lingoWarningSoft : Color.lingoSuccess.opacity(0.12))
                                            .clipShape(Capsule())
                                    }

                                    Text(word.translation)
                                        .font(.system(size: 14))
                                        .foregroundStyle(Color.lingoTextSecondary)
                                }

                                Spacer()

                                Button {
                                    playAudio(for: word)
                                } label: {
                                    Image(systemName: "speaker.wave.2.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(Color.lingoAccent)
                                        .frame(width: 36, height: 36)
                                        .background(Color.lingoAccentSoft)
                                        .clipShape(Circle())
                                }
                                .accessibilityLabel("Odtwórz \(word.englishTerm)")
                            }
                            .padding(.vertical, 4)
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.lingoBackground)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .background(Color.lingoSurface)
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .lingoCardShadow()

                VStack(spacing: 12) {
                    Button("Zakończ lekcję") {
                        if !hasReportedCompletion {
                            hasReportedCompletion = true
                            onComplete?()
                        }
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle())

                    if unknownCount > 0 {
                        Button("Powtórz nieznane (\(unknownCount))", action: retryUnknownWords)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.lingoAccent)
                            .padding(.vertical, 8)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 16)
        }
    }

    private func statBox(title: String, value: String, isWarning: Bool = false) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(isWarning ? Color.lingoWarningText : Color.lingoAccent)
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Color.lingoTextSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(isWarning ? Color.lingoWarningSoft : Color.lingoAccentSoft)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func playAudio(for word: Word) {
        guard !word.audioName.isEmpty,
              let url = Bundle.main.url(forResource: word.audioName, withExtension: "m4a") else {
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
