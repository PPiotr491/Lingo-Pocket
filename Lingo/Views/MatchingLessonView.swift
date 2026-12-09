import SwiftUI
import AVFoundation

/// Ekran lekcji z dopasowywaniem słówek (EN <-> PL).
struct MatchingLessonView: View {
    let lesson: Lesson
    /// Opcjonalny callback wywoływany po ukończeniu lekcji (przekazuje liczbę przećwiczonych słówek).
    var onComplete: ((Int) -> Void)? = nil

    @Environment(\.dismiss) private var dismiss
    /// Chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta.
    @State private var hasReportedCompletion = false

    // Podział słówek na rundy po maks. 5 par, aby kafelki zawsze mieściły się na jednym ekranie
    private var rounds: [[Word]] {
        let words = lesson.words
        guard !words.isEmpty else { return [] }
        return stride(from: 0, to: words.count, by: 5).map {
            Array(words[$0..<min($0 + 5, words.count)])
        }
    }

    @State private var currentRoundIndex = 0
    @State private var leftWords: [Word] = []
    @State private var rightWords: [Word] = []

    @State private var selectedLeftId: String? = nil
    @State private var selectedRightId: String? = nil
    @State private var matchedInRound: Set<String> = []
    @State private var mismatchedLeftId: String? = nil
    @State private var mismatchedRightId: String? = nil
    @State private var isCheckingPair = false

    @State private var totalMatchedCount = 0
    @State private var mistakesCount = 0
    @State private var isLessonFinished = false
    @State private var shakeTrigger: CGFloat = 0
    @State private var audioPlayer: AVAudioPlayer?

    // Kolory statusów spójne z QuizView (zdefiniowane lokalnie, aby uniknąć kolizji rozszerzeń)
    private let successColor = Color(red: 23 / 255, green: 121 / 255, blue: 74 / 255)
    private let errorColor = Color(red: 198 / 255, green: 40 / 255, blue: 40 / 255)

    private var totalWordsCount: Int {
        lesson.words.count
    }

    private var progressRatio: Double {
        guard totalWordsCount > 0 else { return 0 }
        return Double(totalMatchedCount) / Double(totalWordsCount)
    }

    private var accuracyPercent: Int {
        let totalAttempts = totalMatchedCount + mistakesCount
        guard totalAttempts > 0 else { return 100 }
        return Int((Double(totalMatchedCount) / Double(totalAttempts) * 100).rounded())
    }

    var body: some View {
        VStack(spacing: 20) {
            if rounds.isEmpty {
                emptyStateView
            } else if isLessonFinished {
                summaryView
            } else {
                progressHeader

                VStack(spacing: 6) {
                    Text("Dopasuj pary")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundStyle(Color.lingoTextPrimary)

                    Text("Połącz angielskie słowo z polskim tłumaczeniem")
                        .font(.system(size: 15))
                        .foregroundStyle(Color.lingoTextSecondary)
                        .multilineTextAlignment(.center)
                }

                // Dwie kolumny kafelków: lewa (EN) i prawa (PL)
                HStack(spacing: 12) {
                    VStack(spacing: 12) {
                        ForEach(leftWords) { word in
                            MatchingTile(
                                text: word.englishTerm,
                                state: tileState(for: word.id, isLeft: true),
                                successColor: successColor,
                                errorColor: errorColor
                            )
                            .modifier(MatchingShakeEffect(animatableData: mismatchedLeftId == word.id ? shakeTrigger : 0))
                            .onTapGesture {
                                handleTap(wordId: word.id, isLeft: true)
                            }
                        }
                    }

                    VStack(spacing: 12) {
                        ForEach(rightWords) { word in
                            MatchingTile(
                                text: word.translation,
                                state: tileState(for: word.id, isLeft: false),
                                successColor: successColor,
                                errorColor: errorColor
                            )
                            .modifier(MatchingShakeEffect(animatableData: mismatchedRightId == word.id ? shakeTrigger : 0))
                            .onTapGesture {
                                handleTap(wordId: word.id, isLeft: false)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)

                Spacer()
            }
        }
        .padding(.top, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle(lesson.title)
        .navigationBarTitleDisplayMode(.inline)
        // Na podsumowaniu wyjście tylko przez „Zakończ lekcję”, żeby ukończenie zawsze trafiło do onComplete.
        .navigationBarBackButtonHidden(isLessonFinished)
        .toolbar(.hidden, for: .tabBar)
        .onAppear {
            if leftWords.isEmpty {
                setupRound(index: 0)
            }
        }
    }

    // MARK: - Podwidoki

    private var progressHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Dopasowano \(totalMatchedCount) z \(totalWordsCount)")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(Color.lingoTextSecondary)

                Spacer()

                if rounds.count > 1 {
                    Text("Runda \(currentRoundIndex + 1)/\(rounds.count)")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.lingoAccent)
                }
            }

            ProgressView(value: progressRatio)
                .tint(Color.lingoAccent)
        }
        .padding(.horizontal, 16)
    }

    private var summaryView: some View {
        VStack(spacing: 24) {
            Spacer()

            VStack(spacing: 16) {
                Image(systemName: "checkmark.seal.fill")
                    .font(.system(size: 56))
                    .foregroundStyle(successColor)

                Text("Świetna robota!")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color.lingoTextPrimary)

                Text("Ukończyłeś lekcję „\(lesson.title)”")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 16) {
                    statBox(title: "Słówka", value: "\(totalWordsCount)")
                    statBox(title: "Skuteczność", value: "\(accuracyPercent)%")
                    statBox(title: "Pomyłki", value: "\(mistakesCount)")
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

            Button("Zakończ lekcję") {
                if !hasReportedCompletion {
                    hasReportedCompletion = true
                    onComplete?(totalWordsCount)
                }
                dismiss()
            }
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

    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Spacer()
            Text("Ta lekcja nie zawiera jeszcze słówek do dopasowania.")
                .font(.system(size: 16))
                .foregroundStyle(Color.lingoTextSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
        }
    }

    // MARK: - Logika gry

    private func setupRound(index: Int) {
        guard rounds.indices.contains(index) else { return }
        let roundWords = rounds[index]
        currentRoundIndex = index
        leftWords = roundWords.shuffled()
        rightWords = roundWords.shuffled()
        matchedInRound = []
        selectedLeftId = nil
        selectedRightId = nil
        mismatchedLeftId = nil
        mismatchedRightId = nil
        isCheckingPair = false
    }

    private func tileState(for wordId: String, isLeft: Bool) -> MatchingTile.TileState {
        if matchedInRound.contains(wordId) {
            return .matched
        }
        if isLeft && mismatchedLeftId == wordId {
            return .mismatched
        }
        if !isLeft && mismatchedRightId == wordId {
            return .mismatched
        }
        if (isLeft && selectedLeftId == wordId) || (!isLeft && selectedRightId == wordId) {
            return .selected
        }
        return .normal
    }

    private func handleTap(wordId: String, isLeft: Bool) {
        guard !isCheckingPair, !matchedInRound.contains(wordId) else { return }

        if isLeft {
            selectedLeftId = (selectedLeftId == wordId) ? nil : wordId
        } else {
            selectedRightId = (selectedRightId == wordId) ? nil : wordId
        }

        if let leftId = selectedLeftId, let rightId = selectedRightId {
            evaluatePair(leftId: leftId, rightId: rightId)
        }
    }

    private func evaluatePair(leftId: String, rightId: String) {
        isCheckingPair = true

        if leftId == rightId {
            // Poprawne dopasowanie
            playDingSound()
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                matchedInRound.insert(leftId)
                totalMatchedCount += 1
                selectedLeftId = nil
                selectedRightId = nil
            }
            isCheckingPair = false

            // Sprawdź, czy cała runda została ukończona
            if matchedInRound.count == leftWords.count {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) {
                    if currentRoundIndex + 1 < rounds.count {
                        withAnimation(.easeInOut(duration: 0.3)) {
                            setupRound(index: currentRoundIndex + 1)
                        }
                    } else {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            isLessonFinished = true
                        }
                    }
                }
            }
        } else {
            // Błędna para
            mistakesCount += 1
            withAnimation(.easeInOut(duration: 0.35)) {
                mismatchedLeftId = leftId
                mismatchedRightId = rightId
                shakeTrigger += 1
            }

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.55) {
                withAnimation(.easeOut(duration: 0.2)) {
                    mismatchedLeftId = nil
                    mismatchedRightId = nil
                    selectedLeftId = nil
                    selectedRightId = nil
                    isCheckingPair = false
                }
            }
        }
    }

    private func playDingSound() {
        guard let url = Bundle.main.url(forResource: "ding", withExtension: "m4a") else { return }
        audioPlayer = try? AVAudioPlayer(contentsOf: url)
        audioPlayer?.play()
    }
}

// MARK: - Pojedynczy kafelek i efekt trzęsienia

private struct MatchingTile: View {
    enum TileState {
        case normal, selected, matched, mismatched
    }

    let text: String
    let state: TileState
    let successColor: Color
    let errorColor: Color

    var body: some View {
        HStack {
            Text(text)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(textColor)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 12)
        .frame(height: 64)
        .background(backgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(borderColor, lineWidth: state == .normal ? 0 : 2)
        )
        .lingoCardShadow()
        .opacity(state == .matched ? 0.45 : 1.0)
        .scaleEffect(state == .selected ? 1.03 : 1.0)
    }

    private var textColor: Color {
        switch state {
        case .normal: return Color.lingoTextPrimary
        case .selected: return Color.lingoAccent
        case .matched: return successColor
        case .mismatched: return errorColor
        }
    }

    private var backgroundColor: Color {
        switch state {
        case .normal: return Color.lingoSurface
        case .selected: return Color.lingoAccentSoft
        case .matched: return successColor.opacity(0.12)
        case .mismatched: return errorColor.opacity(0.12)
        }
    }

    private var borderColor: Color {
        switch state {
        case .normal: return .clear
        case .selected: return Color.lingoAccent
        case .matched: return successColor
        case .mismatched: return errorColor
        }
    }
}

private struct MatchingShakeEffect: GeometryEffect {
    var amount: CGFloat = 8
    var shakesPerUnit = 3
    var animatableData: CGFloat

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(
            CGAffineTransform(
                translationX: amount * sin(animatableData * .pi * CGFloat(shakesPerUnit)),
                y: 0
            )
        )
    }
}

#Preview {
    NavigationStack {
        if let lesson = ContentViewModel().categories
            .flatMap(\.lessons)
            .first {
            MatchingLessonView(lesson: lesson)
        }
    }
}
