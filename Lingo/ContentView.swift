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
                    // Tymczasowo pierwsze słówko; talia całej lekcji to osobny krok.
                    if let word = lesson.words.first {
                        FlashcardsView(currentWord: word)
                    } else {
                        Text("Ta lekcja nie ma jeszcze słówek")
                            .font(.system(size: 17))
                            .foregroundStyle(Color.lingoTextSecondary)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.lingoBackground.ignoresSafeArea())
                    }
                case .video(let lesson):
                    VideoLessonView(lesson: lesson)
                case .matching(let lesson):
                    MatchingLessonView(lesson: lesson) { _ in
                        progressStore.markCompleted(lesson)
                    }
                }
            }
        }
        .environment(progressStore)
    }
}

#Preview {
    ContentView()
        .environmentObject(ProgressManager())
}
