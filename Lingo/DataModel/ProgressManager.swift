import SwiftUI
import Combine

final class ProgressManager: ObservableObject {
    @AppStorage("dailyGoal") var dailyGoal: Int = 5
    @AppStorage("lessonsCompletedToday") var lessonsCompletedToday: Int = 0
    @AppStorage("totalLessonsCompleted") var totalLessonsCompleted: Int = 0
    @AppStorage("currentStreak") var currentStreak: Int = 0
    
    @AppStorage("lastActivityDate") private var lastActivityDate: String = ""
    @AppStorage("lastStreakIncrementDate") private var lastStreakIncrementDate: String = ""
    
    init() {
        refreshDailyState()
    }
    
    func refreshDailyState() {
        let today = formattedDate(Date())
        if lastActivityDate != today {
            lessonsCompletedToday = 0
        }
        if !lastStreakIncrementDate.isEmpty {
            let yesterday = formattedDate(Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date())
            if lastStreakIncrementDate != today && lastStreakIncrementDate != yesterday {
                currentStreak = 0
            }
        }
    }
    
    /// Wywołuj po ukończeniu lekcji (Quiz, Fiszki, Wideo)
    func completeLesson() {
        refreshDailyState()
        let today = formattedDate(Date())
        
        lessonsCompletedToday += 1
        totalLessonsCompleted += 1
        lastActivityDate = today
        
        // Streak rośnie dopiero gdy użytkownik dobije do dziennego celu (raz na dzień)
        if lessonsCompletedToday >= dailyGoal && lastStreakIncrementDate != today {
            currentStreak += 1
            lastStreakIncrementDate = today
        }
        
        objectWillChange.send()
    }
    
    func updateDailyGoal(_ newGoal: Int) {
        dailyGoal = max(1, newGoal)
        // Jeśli po obniżeniu celu użytkownik już go dzisiaj spełnia, zaliczamy streak
        let today = formattedDate(Date())
        if lessonsCompletedToday >= dailyGoal && lastStreakIncrementDate != today {
            currentStreak += 1
            lastStreakIncrementDate = today
        }
        objectWillChange.send()
    }
    
    /// Zeruje postęp; dzienny cel zostaje, bo to ustawienie.
    func resetProgress() {
        lessonsCompletedToday = 0
        totalLessonsCompleted = 0
        currentStreak = 0
        lastActivityDate = ""
        lastStreakIncrementDate = ""
        objectWillChange.send()
    }
    
    var progressRatio: Double {
        guard dailyGoal > 0 else { return 0 }
        return min(Double(lessonsCompletedToday) / Double(dailyGoal), 1.0)
    }
    
    var remainingLessons: Int {
        max(0, dailyGoal - lessonsCompletedToday)
    }
    
    var statusMessage: String {
        if lessonsCompletedToday >= dailyGoal {
            return "Cel na dziś osiągnięty! Seria utrzymana."
        }
        let noun = remainingLessons == 1 ? "lekcja" : ((2...4).contains(remainingLessons % 10) && !(12...14).contains(remainingLessons % 100) ? "lekcje" : "lekcji")
        return "Jeszcze \(remainingLessons) \(noun) i cel na dziś osiągnięty!"
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
