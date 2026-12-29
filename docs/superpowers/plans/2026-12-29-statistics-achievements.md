# Statystyki i osiągnięcia – plan implementacji

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [x]`) syntax for tracking.

**Goal:** Profil z prawdziwym czasem nauki, liczbą różnych słówek i 12 odznakami zapisanymi na stałe.

**Architecture:** `StudyStatsStore` (wzór: `LessonProgressStore`, `UserDefaults` w `init`) zapisuje czas, wyniki i zdobyte odznaki. `Achievement` to czysta lista warunków na `AchievementStats`. `ContentView` jest jedynym miejscem łączenia: mierzy czas ze stosu nawigacji, zgłasza ukończenia i odświeża odznaki; `ProfileView` tylko czyta.

**Tech Stack:** Swift 5 / SwiftUI, Observation, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-29-statistics-achievements-design.md`

## Global Constraints
- Domyślna izolacja `MainActor`, język Swift 5; teksty po polsku, dokładnie jak w specyfikacji.
- Bez nowych kolorów i grafik; `Color.lingo*` z `Theme.swift`.
- Testy: `swift test` z kopią `Lingo/DataModel/*.swift` (bez plików SwiftUI) i `LingoTests/*.swift`.

## Review Focus
- Nauka przez północ → minuty w obu dniach (`studyAcrossMidnightSplitsDays`).
- Zegar cofnięty w trakcie lekcji → brak ujemnego czasu (`clockMovedBackAddsNothing`).
- Utrata serii po zdobyciu odznaki → odznaka zostaje (`earnedBadgeStaysAfterStreakIsLost`).
- Reset → żadna odznaka nie wraca przy ponownym odświeżeniu (`resetClearsEverything`).
- Podwójne start/stop (powrót z tła) → czas liczony raz (`repeatedStartDoesNotDoubleCount`).

### Task 1: `StudyStatsStore` – `Lingo/DataModel/StudyStatsStore.swift`, testy `LingoTests/StudyStatsStoreTests.swift`
**Produces:** `LessonResult { finished, quiz(mistakes: Int), matching(mistakes: Int) }`; `StudyStatsStore(defaults:calendar:)` z `record: StudyRecord`, `startStudying(at:)`, `stopStudying(at:)`, `recordCompletion(_:at:)`, `lastWeek(endingAt:) -> [DailyStudy]`, `learningSinceText(now:) -> String?`, `refreshBadges(_ stats: AchievementStats)`, `reset()`.
- [x] Testy z Review Focus oraz zapis/odczyt, tydzień, podpis; czerwone → implementacja → zielone.

### Task 2: odznaki i słówka – `Lingo/DataModel/Achievements.swift`, `ProfileData.swift`, testy `AchievementsTests.swift`, `ProfileDataTests.swift`
**Produces:** `learnedWordsCount(in: [Category], completedIDs: Set<String>) -> Int`; `AchievementStats(streak:lessons:categories:completedIDs:record:)`; `Achievement.all: [Achievement]`; `Achievement.badges(earnedIDs:) -> [ProfileBadge]`; `ProfileBadge.systemImage: String`; `profileLevelText(since: String?) -> String`.
- [x] Testy progów (tuż pod i na progu), kolejności 12 odznak, powtórzonych słówek; `ProfileSampleData` usunięte.

### Task 3: podpięcie – `ContentView`, `AppRoute`, `QuizView`, `MatchingLessonView`, `ProfileView`, `SettingsView`, `LessonProgressStore`, `ProgressManager`
**Consumes:** interfejsy z Task 1 i 2. **Produces:** `AppRoute.isLesson: Bool`, `LessonProgressStore.reset()`, `ProgressManager.completeLesson()`, `ProgressManager.resetProgress()`.
- [x] Testy `isLesson` i `resetClearsCompletedLessons`; potem widoki.
- [x] README: „Osiągnięcia” i „Zbieranie statystyk” jako `**wykonane**`, bez nieaktualnych notatek.
- [x] Wszystkie testy logiki; kontrola składni widoków `swiftc -parse`.
- [ ] Build w CI po wypchnięciu i sprawdzenie w symulatorze.
