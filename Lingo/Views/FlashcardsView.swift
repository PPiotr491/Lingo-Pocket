import SwiftUI
import AVFoundation

struct FlashcardsView: View {
    @Environment(\.dismiss) private var dismiss
    /// Chroni przed podwójnym zgłoszeniem w jednej wizycie; powtórka lekcji to nowa wizyta.
    @State private var hasReportedCompletion = false

    @State private var isFlipped = false
    @State private var isLessonFinished = false
    @State private var knewWord = true
    @State private var audioPlayer: AVAudioPlayer?

    let currentWord: Word
    /// Wywoływany przy ukończeniu lekcji; zapis postępu podpina `ContentView`.
    var onComplete: (() -> Void)? = nil

    private let successColor = Color(red: 23 / 255, green: 121 / 255, blue: 74 / 255)

    var body: some View {
        VStack(spacing: 30) {
            if isLessonFinished {
                summaryView
            } else {
                // 1. Górny pasek
                HStack {
                    Text("Fiszki: Jedzenie")
                        .font(.headline)
                    Spacer()
                    Text("38%")
                        .foregroundColor(.blue)
                }
                .padding(.horizontal)
                
                // 2. Interaktywna Karta z animacją 3D
                ZStack {
                    RoundedRectangle(cornerRadius: 24)
                        .fill(Color.white)
                        .shadow(color: Color.lingoCardShadow.opacity(0.8), radius: 10, x: 0, y: 5)
                    
                    if isFlipped {
                        Text(currentWord.translation)
                            .font(.largeTitle)
                            .bold()
                            .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    } else {
                        VStack {
                            // Docelowe ładowanie obrazu
                            Image(currentWord.imageName)
                                .resizable()
                                .scaledToFill()
                                .frame(height: 200)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                                .padding()
                            
                            Text(currentWord.englishTerm)
                                .font(.largeTitle)
                                .bold()
                            
                            Text(currentWord.transcription)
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
                
                // 3. Pełna implementacja odtwarzacza Audio
                Button(action: playAudio) {
                    Image(systemName: "play.circle.fill")
                        .resizable()
                        .frame(width: 50, height: 50)
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                // 4. Dolne przyciski
                HStack(spacing: 20) {
                    Button(action: {
                        if !isFlipped {
                            withAnimation(.easeInOut(duration: 0.4)) {
                                isFlipped = true
                            }
                        } else {
                            knewWord = false
                            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                                isLessonFinished = true
                            }
                        }
                    }) {
                        Text("Nie znam")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .foregroundColor(.blue)
                            .cornerRadius(12)
                    }
                    
                    Button(action: {
                        knewWord = true
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            isLessonFinished = true
                        }
                    }) {
                        Text("Znam")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal)
                .padding(.bottom)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
    }

    // MARK: - Podsumowanie lekcji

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

                Text("Ukończyłeś sesję fiszek")
                    .font(.system(size: 16))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .multilineTextAlignment(.center)

                HStack(spacing: 12) {
                    statBox(title: "Słówka", value: "1")
                    statBox(title: "Status", value: knewWord ? "Opanowane" : "Powtórka")
                }
                .padding(.top, 4)

                // Karta powtórzeniowa przećwiczonego słówka z odsłuchem
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(currentWord.englishTerm)
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(Color.lingoTextPrimary)
                        Text("\(currentWord.transcription) · \(currentWord.translation)")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.lingoTextSecondary)
                    }

                    Spacer()

                    Button(action: playAudio) {
                        Image(systemName: "speaker.wave.2.fill")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundStyle(Color.lingoAccent)
                            .frame(width: 40, height: 40)
                            .background(Color.lingoAccentSoft)
                            .clipShape(Circle())
                    }
                }
                .padding(14)
                .background(Color.lingoBackground)
                .clipShape(RoundedRectangle(cornerRadius: 14))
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
                    onComplete?()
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
                .font(.system(size: 18, weight: .bold))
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
    
    private func playAudio() {
        guard let url = Bundle.main.url(forResource: currentWord.audioName, withExtension: "m4a") else {
            print("Nie znaleziono pliku: \(currentWord.audioName).m4a")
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
    FlashcardsView(currentWord: Word(id: "test_1", englishTerm: "apple", transcription: "/ˈæp.əl/", translation: "jabłko", imageName: "word-apple", audioName: "apple"))
}
