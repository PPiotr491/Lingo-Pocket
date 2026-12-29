import AVFoundation

/// Odtwarza wymowę słówek i dźwięki odpowiedzi; nowy dźwięk zastępuje poprzedni.
/// Milczy przy wyciszonym iPhonie i nie przerywa muzyki z innych aplikacji (kategoria `.ambient`).
final class SoundPlayer {
    /// Trzymany, bo odtwarzanie kończy się razem z obiektem odtwarzacza.
    private var player: AVAudioPlayer?

    /// Wymowa słówka z `Lingo/Media/Words`; `audioName` z data.json to nazwa pliku.
    func playWord(_ audioName: String) {
        playFile(audioName)
    }

    /// Dźwięk odpowiedzi, jeśli „Efekty dźwiękowe” są włączone w ustawieniach.
    func play(_ effect: SoundEffect) {
        guard SoundEffect.isEnabled() else { return }
        playFile(effect.rawValue)
    }

    private func playFile(_ name: String) {
        // Dla pustej nazwy Bundle zwraca pierwszy lepszy plik .m4a.
        guard !name.isEmpty, let url = Bundle.main.url(forResource: name, withExtension: "m4a") else {
            print("Nie znaleziono pliku: \(name).m4a")
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient)
            player = try AVAudioPlayer(contentsOf: url)
            player?.play()
        } catch {
            print("Błąd odtwarzania audio: \(error.localizedDescription)")
        }
    }
}
