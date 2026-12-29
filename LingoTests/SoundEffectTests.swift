import Foundation
import Testing
@testable import Lingo

// Przełącznik „Efekty dźwiękowe” z ustawień; każdy test ma własny, pusty UserDefaults.

private func freshDefaults() -> UserDefaults {
    let suite = "SoundEffectTests-\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defaults.removePersistentDomain(forName: suite)
    return defaults
}

@Test func effectsAreOnByDefault() {
    #expect(SoundEffect.isEnabled(in: freshDefaults()))
}

@Test func effectsFollowSetting() {
    let defaults = freshDefaults()

    defaults.set(false, forKey: "soundEffectsEnabled")
    #expect(!SoundEffect.isEnabled(in: defaults))

    defaults.set(true, forKey: "soundEffectsEnabled")
    #expect(SoundEffect.isEnabled(in: defaults))
}
