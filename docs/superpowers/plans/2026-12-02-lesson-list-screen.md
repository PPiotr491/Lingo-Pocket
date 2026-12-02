# Ekran listy lekcji (ekran 03) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Zastąpić placeholder `LessonListView` ekranem 03 z makiety: filtry poziomu, postęp kategorii, wiersze lekcji z typem i stanem „Ukończone", nawigacja do ekranu właściwego dla typu lekcji.

**Architecture:** Logika (filtr, postęp, teksty, mapowanie typ → ekran) w małych, czystych typach w `DataModels.swift`, żeby dało się ją testować bez UI. Stan ukończenia trzyma `LessonProgressStore` (`@Observable`, `UserDefaults`), wstrzykiwany przez `.environment`. Widok tylko czyta store; zapis robi ekran lekcji przez `markCompleted`.

**Tech Stack:** Swift / SwiftUI, Observation, Swift Testing (jeśli powstanie cel testowy, patrz Task 0), iOS 27 (CI buduje na 26).

**Spec:** `docs/superpowers/specs/2026-12-02-lesson-list-design.md` (makieta: `Lingo_Pocket_dokumentacja.pdf`, rozdz. 5.3, str. 8).

## Global Constraints

- Interfejs po polsku; teksty użytkownika dokładnie jak w makiecie: „Wszystkie", „A1", „A2", „Ukończono X z N lekcji", „Ukończone", „Wideo".
- Kolory i cienie wyłącznie z `Theme.swift` (`lingoSurface`, `lingoCardShadow()`, `lingoAccent`, `lingoTextPrimary`, `lingoTextSecondary`, `lingoBackground`); nowy kolor sukcesu `#17794A` jako `Color.lingoSuccess`.
- Zaokrąglenia 16 pt dla wiersza, margines poziomy 16 pt, obszary dotykowe ≥ 44 × 44 pt.
- Animacja wierszy: opóźnienie 0,05 s × indeks, fade + przesunięcie 12 pt.
- Nie ruszać logiki streaka ani Tab Bara; nie importować `ProgressManager`.
- Kompilacja musi przejść na iOS 26 (CI obniża target): bez API z iOS 27.

## Review Focus

1. Kategoria bez lekcji (`cat_2` „Podróże"): „Ukończono 0 z 0 lekcji", 0%, pasek pusty, komunikat „Brak lekcji w tej kategorii", bez dzielenia przez zero. → test w Task 1 i Task 3.
2. Filtr bez wyników (A2 w kategorii z samymi A1): lista pusta z komunikatem „Brak lekcji na tym poziomie", chipy filtra nadal widoczne. → Task 3.
3. Lekcja bez słówek (wideo): wiersz nie pokazuje „0 słówek". → test w Task 1.
4. Zapisane id nieistniejącej już lekcji: postęp liczy tylko lekcje z danej kategorii, nigdy > 100%. → test w Task 1.
5. Lekcja typu `quiz`: wiersz widoczny, ale bez nawigacji (`QuizView` nie jest sterowany lekcją), bez crasha. → test w Task 4.

---

### Task 0: Cel testowy (opcjonalny, wymaga Xcode na Macu)

Projekt nie ma celu testowego, a CI tylko buduje. Bez niego testy z Task 1, 2, 4 nie mają gdzie się uruchomić.

**Files:**
- Modify: `Lingo.xcodeproj/project.pbxproj` (przez Xcode, nie ręcznie)
- Create: `LingoTests/` (folder celu)
- Modify: `.github/workflows/ios.yml` (krok `xcodebuild test`)

- [ ] **Step 1:** W Xcode: File → New → Target → Unit Testing Bundle, nazwa `LingoTests`, framework Swift Testing, Target to be Tested: `Lingo`. Commit zmiany `project.pbxproj`.
- [ ] **Step 2:** Dodać do `ios.yml` krok `xcodebuild test -project Lingo.xcodeproj -scheme Lingo -destination 'platform=iOS Simulator,name=iPhone 16'` po kroku Build.
- [ ] **Step 3:** Zweryfikować: pusty test `@Test func smoke() { #expect(true) }` przechodzi lokalnie i w CI.

Jeśli celu nie będzie: pomiń Task 0; w Task 1, 2, 4 kroki „Run test" zastąp budowaniem (`xcodebuild ... build` lub CI), a pliki testów zostaw jako `LingoTests/*.swift` poza targetem.

### Task 1: Model, dane i czysta logika

**Files:**
- Modify: `Lingo/DataModel/DataModels.swift`
- Modify: `Lingo/DataModel/data.json`
- Test: `LingoTests/LessonListLogicTests.swift`

**Interfaces:**
- Consumes: istniejące `Word`, `Lesson`, `Category`, `Category.lessonCountText`.
- Produces:
  - `enum LessonType: String, Codable, Hashable { case flashcards, video, matching, quiz; var label: String }` (etykiety: „Fiszki", „Wideo", „Dopasowanie", „Quiz")
  - `Lesson.type: LessonType`, `Lesson.imageName: String` (nowe pola, wymagane w JSON)
  - `enum LessonFilter: CaseIterable, Hashable { case all, a1, a2; var label: String; func matches(_ lesson: Lesson) -> Bool }`
  - `struct CategoryProgress: Equatable { let completed: Int; let total: Int; var percent: Int; var text: String }`
  - `extension Category { func progress(completedIDs: Set<String>) -> CategoryProgress }`
  - `extension Lesson { var wordCountText: String?; var metaText: String }`
  - `func polishPlural(_ count: Int, one: String, few: String, many: String) -> String`

- [ ] **Step 1: Write the failing tests** w `LessonListLogicTests.swift` (Swift Testing, lekcje budowane literałami):
  - `progressRoundsHalfUp`: 3 z 24 ukończonych → `percent == 13`, `text == "Ukończono 3 z 24 lekcji"`.
  - `progressEmptyCategory`: kategoria bez lekcji → `completed == 0`, `total == 0`, `percent == 0`.
  - `progressIgnoresStaleIDs`: `completedIDs` zawiera id spoza kategorii → liczy się tylko przecięcie, `percent <= 100`.
  - `filterMatchesLevel`: `.all` pasuje do A1 i A2; `.a1` tylko do A1; `.a2` tylko do A2.
  - `metaTextOmitsZeroWords`: lekcja wideo bez słówek, 6 min → `"6 min · Wideo"`; lekcja z 8 słówkami, 5 min, fiszki → `"8 słówek · 5 min · Fiszki"`.
  - `wordCountPlural`: 1 → „1 słówko", 2 → „2 słówka", 5 → „5 słówek", 12 → „12 słówek", 22 → „22 słówka".
  - `lessonDecodesType`: JSON z `"type": "matching"` dekoduje się do `.matching`.
- [ ] **Step 2: Run tests, expect FAIL** (brak typów): `xcodebuild test -project Lingo.xcodeproj -scheme Lingo -destination 'platform=iOS Simulator,name=iPhone 16' -only-testing:LingoTests/LessonListLogicTests`
- [ ] **Step 3: Implement** typy z bloku Interfaces w `DataModels.swift`. `percent` zaokrągla w górę przy .5 (`.rounded()` domyślne reguły), 0 dla `total == 0`. `metaText` składa tylko niepuste segmenty łączone „ · ". `polishPlural` używa tej samej reguły co `Category.lessonCountText` (2–4 poza 12–14).
- [ ] **Step 4: Update `data.json`:** do `les_1` dodać `"type": "flashcards"`, `"imageName": "lesson-breakfast"`; do `les_2` `"type": "video"`, `"imageName": "lesson-cafe"`. Dodać do `cat_1` trzy lekcje: Na targu (`lesson-market`, A1, 5 min, `matching`), W restauracji (`lesson-restaurant`, A2, 7 min, `flashcards`), Zakupy spożywcze (`lesson-groceries`, A2, 6 min, `matching`), każda z 2–3 słówkami (jako `imageName` słówka użyć tymczasowo `word-apple`, do wymiany przy punkcie „Więcej assetów"), żeby filtr A2 miał wyniki.
- [ ] **Step 5: Run tests, expect PASS**, potem budowanie bez błędów dekodowania (przy starcie nie ma „Błąd podczas ładowania JSON").
- [ ] **Step 6: Commit** `feat: lesson type, image and list logic`

### Task 2: LessonProgressStore

**Files:**
- Create: `Lingo/DataModel/LessonProgressStore.swift`
- Test: `LingoTests/LessonProgressStoreTests.swift`

**Interfaces:**
- Consumes: `Lesson` (tylko `id`).
- Produces: `@Observable final class LessonProgressStore { init(defaults: UserDefaults = .standard); private(set) var completedIDs: Set<String>; func isCompleted(_ lesson: Lesson) -> Bool; func markCompleted(_ lesson: Lesson); var onCompleted: ((Lesson) -> Void)? }`

- [ ] **Step 1: Write the failing tests** (UserDefaults z `suiteName` unikalnym na test):
  - `startsEmpty`: nowy store → `completedIDs.isEmpty`.
  - `markCompletedPersists`: po `markCompleted(lekcja)` nowy store na tych samych defaults → `isCompleted(lekcja) == true`.
  - `markCompletedIsIdempotent`: dwa wywołania → `completedIDs.count == 1`.
  - `hookFiresOnEveryCall`: `onCompleted` wywołane przy każdym `markCompleted` (streak sam zdecyduje o powtórkach; decyzja odłożona zgodnie ze spec).
- [ ] **Step 2: Run tests, expect FAIL.**
- [ ] **Step 3: Implement** `LessonProgressStore`; zapis jako `[String]` pod kluczem `"completedLessonIDs"`; `onCompleted` jest nieużywany w aplikacji (pod streak).
- [ ] **Step 4: Run tests, expect PASS.**
- [ ] **Step 5: Commit** `feat: lesson progress store`

### Task 3: Widok listy lekcji

**Files:**
- Modify: `Lingo/Theme/Theme.swift` (dodać `static let lingoSuccess = Color(hex: 0x17794A)`)
- Modify: `Lingo/Views/LessonListView.swift` (przepisać; usunąć komentarz z `LessonTile` i tymczasowy przycisk po merge'u `matching-lesson`)

**Interfaces:**
- Consumes: `Category`, `LessonFilter`, `Category.progress(completedIDs:)`, `Lesson.metaText`, `LessonProgressStore` z `@Environment(LessonProgressStore.self)`, `ContentView.Route.route(for:)` z Task 4 (do czasu Task 4 wiersz używa `NavigationLink(value:)` z tym wywołaniem; Task 3 i 4 wykonywać po kolei).
- Produces: `LessonListView(category: Category)` (sygnatura bez zmian), prywatne `LessonRow(lesson:index:isCompleted:)` i `LevelFilterBar(selection:)`.

- [ ] **Step 1: Implement** ekran wg makiety (str. 8): `ScrollView` + `LazyVStack`, na górze `LevelFilterBar` (kapsuły Wszystkie/A1/A2, aktywna `lingoAccent` z białym tekstem, nieaktywna jasna), pod nią wiersz „Ukończono X z N lekcji" z procentem po prawej i paskiem postępu (`category.progress(completedIDs:)`, zawsze cała kategoria), dalej `LessonRow` w kartach jak `CategoryTile` (miniatura 56 × 56 z zaokrągleniem, tytuł 17 semibold, `metaText` 13 secondary, „Ukończone" w `lingoSuccess` gdy `isCompleted`, szewron). Stany puste: „Brak lekcji w tej kategorii" (kategoria pusta), „Brak lekcji na tym poziomie" (filtr bez wyników). Kaskada: `LessonRow` ustawia `visible` w `onAppear` z `.animation(.easeOut(duration: 0.3).delay(Double(index) * 0.05), value: visible)`, początkowo `opacity(0)` i `offset(y: 12)`. `accessibilityElement(children: .combine)` i `.isButton` na wierszu; etykieta zawiera „Ukończone".
- [ ] **Step 2: Add `#Preview`** dla (a) `categories[0]` z kilkoma ukończonymi (store z `UserDefaults(suiteName:)`) i (b) `categories[1]` (pusta). Oba owinięte `NavigationStack` i `.environment(LessonProgressStore(...))`.
- [ ] **Step 3: Verify:** budowanie przechodzi; w podglądzie (a) filtr A2 pokazuje tylko lekcje A2, pasek i „Ukończono" zgadzają się, (b) pokazuje komunikat pustej kategorii.
- [ ] **Step 4: Commit** `feat: lesson list screen`

### Task 4: Nawigacja, store w aplikacji, README

**Files:**
- Modify: `Lingo/ContentView.swift`
- Modify: `Lingo/Views/HomeView.swift` (tylko preview, jeśli wymaga store)
- Modify: `Lingo/README.md`
- Test: `LingoTests/RouteMappingTests.swift`

**Interfaces:**
- Consumes: `Lesson.type`, `LessonProgressStore`, `MatchingLessonView(lesson:onComplete:)`, `VideoLessonView(lesson:)`, `FlashcardsView(currentWord:)`.
- Produces: `ContentView.Route` rozszerzone o `.flashcards(Lesson)`, `.video(Lesson)`, `.matching(Lesson)`; `static func route(for lesson: Lesson) -> Route?` (nil dla `.quiz`).

- [ ] **Step 1: Write the failing tests** (`RouteMappingTests.swift`): `route(for:)` zwraca `.flashcards` / `.video` / `.matching` dla odpowiednich typów i `nil` dla `.quiz`.
- [ ] **Step 2: Run tests, expect FAIL.**
- [ ] **Step 3: Implement** w `ContentView`: `@State private var progressStore = LessonProgressStore()`, `.environment(progressStore)` na `NavigationStack`, nowe case'y w `navigationDestination`. `.matching` tworzy `MatchingLessonView(lesson: lesson, onComplete: { _ in progressStore.markCompleted(lesson) })`. `.video` otwiera `VideoLessonView(lesson:)`. `.flashcards` tymczasowo otwiera `FlashcardsView` z pierwszym słowem lekcji (lub widok z komunikatem „Ta lekcja nie ma jeszcze słówek", gdy `words` puste); pełna talia to osobny krok (spec, non-goals). Wiersz typu `quiz` renderuje się bez `NavigationLink` (tylko karta). Uzupełnić `#Preview` w `HomeView` i `LessonListView` o `.environment(...)`.
- [ ] **Step 4: Run tests, expect PASS;** build przechodzi (lokalnie lub w CI).
- [ ] **Step 5: README:** w liście TODO oznaczyć „Ekran z listą lekcji (Kaźdy typ lekcji osobno)" jako wykonane (`**...**`, bez `***`, bo niezweryfikowane na urządzeniu).
- [ ] **Step 6: Manual check** na symulatorze (Mac): Home → kategoria → lista; filtr A1/A2; dotknięcie wiersza „W kawiarni" otwiera wideo, „Na targu" dopasowanie; po „Zakończ lekcję" wiersz pokazuje „Ukończone", pasek postępu rośnie, stan zostaje po restarcie aplikacji.
- [ ] **Step 7: Commit** `feat: wire lesson routes and progress store`
