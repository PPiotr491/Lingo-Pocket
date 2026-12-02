import SwiftUI

/// Ekran 03 – Lista lekcji w wybranej kategorii.
struct LessonListView: View {
    let category: Category

    @Environment(LessonProgressStore.self) private var progressStore
    @State private var filter: LessonFilter = .all

    private var visibleLessons: [Lesson] {
        category.lessons.filter(filter.matches)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                LevelFilterBar(selection: $filter)
                CategoryProgressView(progress: category.progress(completedIDs: progressStore.completedIDs))
                lessonList
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.lingoBackground.ignoresSafeArea())
        .navigationTitle(category.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private var lessonList: some View {
        if category.lessons.isEmpty {
            emptyMessage("Brak lekcji w tej kategorii")
        } else if visibleLessons.isEmpty {
            emptyMessage("Brak lekcji na tym poziomie")
        } else {
            LazyVStack(spacing: 12) {
                ForEach(Array(visibleLessons.enumerated()), id: \.element.id) { index, lesson in
                    let row = LessonRow(
                        lesson: lesson,
                        index: index,
                        isCompleted: progressStore.isCompleted(lesson)
                    )
                    // Quiz nie ma jeszcze ekranu sterowanego lekcją – wiersz bez nawigacji.
                    if let route = AppRoute.route(for: lesson) {
                        NavigationLink(value: route) { row }
                            .buttonStyle(.plain)
                    } else {
                        row
                    }
                }
            }
        }
    }

    private func emptyMessage(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 15))
            .foregroundStyle(Color.lingoTextSecondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
    }
}

/// Filtry poziomu: Wszystkie / A1 / A2.
private struct LevelFilterBar: View {
    @Binding var selection: LessonFilter

    var body: some View {
        HStack(spacing: 8) {
            ForEach(LessonFilter.allCases, id: \.self) { option in
                let isSelected = option == selection
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) { selection = option }
                } label: {
                    Text(option.label)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.white : Color.lingoTextPrimary)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 44)
                        .background(isSelected ? Color.lingoAccent : Color.lingoSurface, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
            }
        }
    }
}

/// „Ukończono X z N lekcji”, procent i pasek postępu całej kategorii.
private struct CategoryProgressView: View {
    let progress: CategoryProgress

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text(progress.text)
                    .foregroundStyle(Color.lingoTextSecondary)
                Spacer()
                Text("\(progress.percent)%")
                    .foregroundStyle(Color.lingoAccent)
            }
            .font(.system(size: 15))

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.lingoAccent.opacity(0.15))
                    Capsule()
                        .fill(Color.lingoAccent)
                        .frame(width: proxy.size.width * CGFloat(progress.percent) / 100)
                }
            }
            .frame(height: 8)
            .animation(.easeOut(duration: 0.5), value: progress.percent)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(progress.text), \(progress.percent) procent")
    }
}

/// Wiersz lekcji: miniatura, tytuł, opis i stan ukończenia; pojawia się kaskadowo.
private struct LessonRow: View {
    let lesson: Lesson
    let index: Int
    let isCompleted: Bool

    @State private var visible = false

    private var isNavigable: Bool {
        AppRoute.route(for: lesson) != nil
    }

    var body: some View {
        HStack(spacing: 12) {
            Image(lesson.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: 56, height: 56)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(lesson.title)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(Color.lingoTextPrimary)
                Text(lesson.metaText)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .lineLimit(1)
                // Osobna linia, żeby „Ukończone” nie było ucinane przy dłuższym opisie.
                if isCompleted {
                    Label("Ukończone", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.lingoSuccess)
                }
            }

            Spacer(minLength: 8)

            if isNavigable {
                Image(systemName: "chevron.right")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Color.lingoTextSecondary)
                    .accessibilityHidden(true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.lingoSurface)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .lingoCardShadow()
        .contentShape(RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isNavigable ? .isButton : [])
        .opacity(visible ? 1 : 0)
        .offset(y: visible ? 0 : 12)
        .onAppear {
            withAnimation(.easeOut(duration: 0.3).delay(Double(index) * 0.05)) {
                visible = true
            }
        }
    }
}

/// Store do podglądów: osobny UserDefaults i wybrane lekcje oznaczone jako ukończone.
private func previewStore(completed: Set<String>) -> LessonProgressStore {
    let defaults = UserDefaults(suiteName: "LessonListPreview")!
    defaults.removeObject(forKey: "completedLessonIDs")
    let store = LessonProgressStore(defaults: defaults)
    for lesson in ContentViewModel().categories.flatMap(\.lessons) where completed.contains(lesson.id) {
        store.markCompleted(lesson)
    }
    return store
}

#Preview("Jedzenie – 2 ukończone") {
    NavigationStack {
        if let category = ContentViewModel().categories.first {
            LessonListView(category: category)
        }
    }
    .environment(previewStore(completed: ["les_1", "les_3"]))
}

#Preview("Pusta kategoria") {
    NavigationStack {
        if let category = ContentViewModel().categories.dropFirst().first {
            LessonListView(category: category)
        }
    }
    .environment(previewStore(completed: []))
}
