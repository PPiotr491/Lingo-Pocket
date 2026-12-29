//
//  ContentView.swift
//  Lingo
//
//  Created by stud on 04/11/2026.
//

import SwiftUI

struct ContentView: View {
    @State private var path: [Route] = []
    @State private var viewModel = ContentViewModel()
    @State private var progressStore = LessonProgressStore()
    @State private var statsStore = StudyStatsStore()
    @EnvironmentObject private var progressManager: ProgressManager
    @Environment(\.scenePhase) private var scenePhase

    typealias Route = AppRoute

    /// Nauka trwa, gdy na wierzchu jest ekran lekcji, a aplikacja jest aktywna.
    private var isStudying: Bool {
        path.last?.isLesson == true && scenePhase == .active
    }

    var body: some View {
        NavigationStack(path: $path) {
            OnboardingView {
                path.append(.home)
            }
            .navigationDestination(for: Route.self) { route in
                switch route {
                case .home:
                    HomeView(categories: viewModel.categories)
                case .lessons(let category):
                    LessonListView(category: category)
                case .flashcards(let lesson):
                    if !lesson.words.isEmpty {
                        FlashcardsView(lesson: lesson) {
                            complete(lesson, .finished)
                        }
                    } else {
                        Text("Ta lekcja nie ma jeszcze słówek")
                            .font(.system(size: 17))
                            .foregroundStyle(Color.lingoTextSecondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.lingoBackground.ignoresSafeArea())
                    }
                case .video(let lesson):
                    VideoLessonView(
                        lesson: lesson,
                        onComplete: { complete(lesson, .finished) },
                        // Film ze słówkami → dopasowanie w miejsce filmu (krok tej samej lekcji).
                        onContinue: AppRoute.nextStep(after: lesson) == nil ? nil : {
                            path = AppRoute.path(path, continuingFrom: lesson)
                        }
                    )
                case .matching(let lesson):
                    MatchingLessonView(lesson: lesson) { mistakes in
                        complete(lesson, .matching(mistakes: mistakes))
                    }
                case .quiz(let lesson):
                    QuizView(lesson: lesson) { mistakes in
                        complete(lesson, .quiz(mistakes: mistakes))
                    }
                case .profile(let username):
                    ProfileView(username: username, categories: viewModel.categories)
                        // Także po powrocie z ustawień, gdzie zmiana celu może podnieść serię.
                        .onAppear(perform: refreshBadges)
                }
            }
        }
        .environment(progressStore)
        .environment(statsStore)
        .onAppear {
            // Każde ukończenie lekcji (także powtórka) liczy się do celu dnia i serii.
            progressStore.onCompleted = { _ in progressManager.completeLesson() }
            refreshBadges()
        }
        .onChange(of: isStudying) { _, isStudying in
            if isStudying {
                statsStore.startStudying()
            } else {
                statsStore.stopStudying()
                refreshBadges()
            }
        }
        .onChange(of: progressManager.currentStreak) { refreshBadges() }
    }

    /// Jedno miejsce łączenia: ukończona lekcja, cel dnia i seria, statystyki, odznaki.
    private func complete(_ lesson: Lesson, _ result: LessonResult) {
        progressStore.markCompleted(lesson)
        statsStore.recordCompletion(result)
        refreshBadges()
    }

    private func refreshBadges() {
        statsStore.refreshBadges(AchievementStats(
            streak: progressManager.currentStreak,
            lessons: progressManager.totalLessonsCompleted,
            categories: viewModel.categories,
            completedIDs: progressStore.completedIDs,
            record: statsStore.record
        ))
    }
}

#Preview {
    ContentView()
        .environmentObject(ProgressManager())
}
