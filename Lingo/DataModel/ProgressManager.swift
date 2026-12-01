import SwiftUI

final class ProgressManager: ObservableObject {
    // Ustawienia użytkownika zapisywane trwale na urządzeniu
    @AppStorage("dailyGoal") var dailyGoal: Int = 3
    @AppStorage("hasSelectedInitialGoal") var hasSelectedInitialGoal: Bool = false
    
    // Postęp dzienny i ogólny
    @AppStorage("lessonsCompletedToday") var lessonsCompletedToday: Int = 0
    @AppStorage("totalLessonsCompleted") var totalLessonsCompleted: Int = 0
    @AppStorage("totalWordsLearned") var totalWordsLearned: Int = 0
    @AppStorage("currentStreak") var currentStreak: Int = 0
    
    // Daty w formacie "yyyy-MM-dd" do pilnowania północy i ciągłości dni
    @AppStorage("lastActivityDate") private var lastActivityDate: String = ""
    @AppStorage("lastStreakIncrementDate") private var lastStreakIncrementDate: String = ""
    
    init() {
        refreshDailyState()
    }
    
    /// Sprawdza, czy nastał nowy dzień. Resetuje licznik dzienny i weryfikuje ciągłość streaka.
    func refreshDailyState() {
        let today = formattedDate(Date())
        
        if lastActivityDate != today {
            lessonsCompletedToday = 0
        }
        
        // Jeśli ostatni cel był wbity wcześniej niż wczoraj (i nie dzisiaj), seria przepada
        if !lastStreakIncrementDate.isEmpty {
            let yesterday = formattedDate(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
            if lastStreakIncrementDate != today && lastStreakIncrementDate != yesterday {
                currentStreak = 0
            }
        }
    }
    
    /// Wywołuj na końcu każdej lekcji (Quiz, Fiszki, Lekcja wideo)
    func completeLesson(wordsCount: Int = 0) {
        refreshDailyState()
        
        let today = formattedDate(Date())
        lessonsCompletedToday += 1
        totalLessonsCompleted += 1
        totalWordsLearned += wordsCount
        lastActivityDate = today
        
        // Streak rośnie dopiero po osiągnięciu celu na dziś (i tylko raz dziennie)
        if lessonsCompletedToday >= dailyGoal && lastStreakIncrementDate != today {
            currentStreak += 1
            lastStreakIncrementDate = today
        }
        
        objectWillChange.send()
    }
    
    func updateDailyGoal(_ newGoal: Int) {
        dailyGoal = max(1, newGoal)
        hasSelectedInitialGoal = true
        objectWillChange.send()
    }
    
    // MARK: - Właściwości pomocnicze dla UI
    
    var progressRatio: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(Double(lessonsCompletedToday) / Double(dailyGoal), 1.0)
    }
    
    var isGoalReachedToday: Bool {
        lessonsCompletedToday >= dailyGoal
    }
    
    var remainingLessons: Int {
        max(0, dailyGoal - lessonsCompletedToday)
    }
    
    var statusMessage: String {
        if isGoalReachedToday {
            return "Cel na dziś osiągnięty! Seria utrzymana."
        }
        return "Jeszcze \(remainingLessons) \(lessonNoun(for: remainingLessons)) i cel na dziś osiągnięty!"
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
    
    private func lessonNoun(for count: Int) -> String {
        if count == 1 { return "lekcja" }
        let mod100 = count % 100
        let mod10 = count % 10
        if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            return "lekcje"
        }
        return "lekcji"
    }
}
