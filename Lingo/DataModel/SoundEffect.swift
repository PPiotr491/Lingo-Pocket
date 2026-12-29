import Foundation

/// Dźwięk odpowiedzi; `rawValue` to nazwa pliku w `Lingo/Media/Sounds`.
enum SoundEffect: String {
    case correct
    case incorrect

    /// Przełącznik „Efekty dźwiękowe” z ustawień; domyślnie włączony.
    static func isEnabled(in defaults: UserDefaults = .standard) -> Bool {
        defaults.object(forKey: "soundEffectsEnabled") as? Bool ?? true
    }
}
