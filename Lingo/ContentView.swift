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
    @EnvironmentObject private var progressManager: ProgressManager

    typealias Route = AppRoute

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
                            progressStore.markCompleted(lesson)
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
                        onComplete: { progressStore.markCompleted(lesson) },
                        // Film ze słówkami → dopasowanie w miejsce filmu (krok tej samej lekcji).
                        onContinue: AppRoute.nextStep(after: lesson) == nil ? nil : {
                            path = AppRoute.path(path, continuingFrom: lesson)
                        }
                    )
                case .matching(let lesson):
                    MatchingLessonView(lesson: lesson) { _ in
                        progressStore.markCompleted(lesson)
                    }
                case .quiz(let lesson):
                    QuizView(lesson: lesson) {
                        progressStore.markCompleted(lesson)
                    }
                case .profile(let username):
                    ProfileView(username: username)
                }
            }
        }
        .environment(progressStore)
        .onAppear {
            // Jedno miejsce łączenia: każde ukończenie lekcji (także powtórka) liczy się do celu dnia i serii.
            progressStore.reportCompletions { progressManager.completeLesson(wordsCount: $0) }
        }
    }
}

#Preview {
    ContentView()
        .environmentObject(ProgressManager())
}
