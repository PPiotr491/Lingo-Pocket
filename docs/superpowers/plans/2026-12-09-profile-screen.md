# Ekran 07 – Profil Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ekran Profil wg makiety (awatar, imię, 3 kafelki z prawdziwymi danymi, wykres i odznaki z przykładowymi danymi), otwierany awatarem w HomeView.

**Architecture:** Czysta logika tekstów kafelków i przykładowe dane (`ProfileSampleData`) w `Lingo/DataModel/ProfileData.swift`, testowane bez SwiftUI. `ProfileView` tylko je wyświetla i czyta `ProgressManager`. Nawigacja przez nową trasę `AppRoute.profile(username:)` w istniejącym `NavigationStack`.

**Tech Stack:** Swift 5 / SwiftUI, Swift Testing (`LingoTests`).

**Spec:** `docs/superpowers/specs/2026-12-09-profile-screen-design.md`

## Global Constraints

- Worktree `C:/Users/Super/Desktop/Studia/iOS/Lingo-Pocket-profile`, branch `profile-screen` (z `main`). Nie ruszać katalogu `Lingo-Pocket` (tam trwa praca nad quizem).
- `ProfileView` tylko czyta `ProgressManager`; żadnych zmian w `ProgressManager`.
- Przykładowe dane wyłącznie w `ProfileSampleData`.
- Teksty: „Poziom A1 · uczy się od 12 października”, „Ostatnie 7 dni”, „52 min nauki”, „Odznaki”, „Zdobyte: 3 z 12”, odznaki „Seria 7 dni”, „100 słówek”, „Mistrz quizu”, „Seria 30 dni” (zablokowana), podpisy kafelków „Seria”, „Słówka”, „Lekcje”.
- Animacje: słupki od 0, 0,6 s ease-out, opóźnienie 0,05 s × indeks; odznaki ze sprężyną.
- Styl z `Theme` (`lingoSurface`, `lingoAccent`, `lingoTextPrimary/Secondary`, `lingoBackground`, `lingoCardShadow()`).
- Poza zakresem: ekran ustawień (zębatka nieaktywna), zbieranie minut, logika odznak, edycja imienia/awatara, Tab Bar.
- Weryfikacja: na tym komputerze nie ma Swift. `LingoTests` uruchamia się tam, gdzie jest toolchain; kompilację – CI po pushu brancha (push tylko za zgodą użytkownika) albo Xcode na Macu.

## Review Focus

1. Seria 0 / 1 / 2 / 5 / 22 dni: poprawna odmiana („0 dni”, „1 dzień”, „2 dni”, „5 dni”, „22 dni”). → test `streakTileUsesPolishPlural` (Task 1).
2. Duże liczby słówek/lekcji (np. 1250): kafelek się nie łamie ani nie ucina cyfr. → `minimumScaleFactor` w kafelku (Task 2), sprawdzić w podglądzie z dużymi wartościami.
3. Powrót z Profilu do Home: HomeView nie gubi stanu (pasek celu się nie resetuje). → symulator (Task 2, Step 6).
4. Wykres, gdy wszystkie minuty = 0 (po podmianie danych w przyszłości): brak dzielenia przez zero. → test `barRatiosHandleAllZero` (Task 1).
5. Duży rozmiar czcionki (Dynamic Type): sekcje przewijają się, nic nie wychodzi poza ekran. → `ScrollView` (Task 2), podgląd z `.dynamicTypeSize(.xxxLarge)`.

---

### Task 1: Logika i przykładowe dane profilu

**Files:**
- Create: `Lingo/DataModel/ProfileData.swift`
- Test: `LingoTests/ProfileDataTests.swift`

**Interfaces:**
- Consumes: `polishPlural(_:one:few:many:)` z `DataModels.swift`.
- Produces:
  ```swift
  struct ProfileStat: Equatable { let value: String; let label: String; let systemImage: String }
  enum ProfileStats {
      /// [Seria, Słówka, Lekcje]; ikony: "flame.fill", "square.on.square", "list.bullet"
      static func tiles(streak: Int, words: Int, lessons: Int) -> [ProfileStat]
  }
  struct DailyStudy: Identifiable, Equatable { let day: String; let minutes: Int; var id: String { day } }
  struct ProfileBadge: Identifiable, Equatable { let id: String; let title: String; let imageName: String?; let isEarned: Bool }
  enum ProfileSampleData {
      static let levelText: String       // "Poziom A1 · uczy się od 12 października"
      static let week: [DailyStudy]      // Pn 4, Wt 7, Śr 5, Cz 10, Pt 4, So 12, Nd 10 (suma 52)
      static let badges: [ProfileBadge]  // streak7/badge-streak, words100/badge-words, quizMaster/badge-quiz (zdobyte), streak30/nil (zablokowana)
      static let totalBadges: Int        // 12
  }
  func studyMinutesText(_ week: [DailyStudy]) -> String          // "52 min nauki"
  func barRatios(_ week: [DailyStudy]) -> [Double]               // minutes / max; same zera → same 0
  func badgesSummaryText(_ badges: [ProfileBadge], total: Int) -> String // "Zdobyte: 3 z 12"
  ```

- [ ] **Step 1: Napisz testy `LingoTests/ProfileDataTests.swift`**

```swift
@Test func tilesShowStatsInOrder() {
    let t = ProfileStats.tiles(streak: 7, words: 126, lessons: 14)
    #expect(t.map(\.value) == ["7 dni", "126", "14"])
    #expect(t.map(\.label) == ["Seria", "Słówka", "Lekcje"])
}

@Test func streakTileUsesPolishPlural() {
    let values = [0, 1, 2, 5, 22].map { ProfileStats.tiles(streak: $0, words: 0, lessons: 0)[0].value }
    #expect(values == ["0 dni", "1 dzień", "2 dni", "5 dni", "22 dni"])
}

@Test func sampleWeekMatchesMockup() {
    #expect(ProfileSampleData.week.map(\.day) == ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"])
    #expect(studyMinutesText(ProfileSampleData.week) == "52 min nauki")
}

@Test func barRatiosAreRelativeToMax() {
    let r = barRatios([DailyStudy(day: "A", minutes: 6), DailyStudy(day: "B", minutes: 12)])
    #expect(r == [0.5, 1.0])
}

@Test func barRatiosHandleAllZero() {
    #expect(barRatios([DailyStudy(day: "A", minutes: 0), DailyStudy(day: "B", minutes: 0)]) == [0, 0])
}

@Test func sampleBadgesMatchMockup() {
    #expect(ProfileSampleData.badges.map(\.title) == ["Seria 7 dni", "100 słówek", "Mistrz quizu", "Seria 30 dni"])
    #expect(ProfileSampleData.badges.map(\.isEarned) == [true, true, true, false])
    #expect(badgesSummaryText(ProfileSampleData.badges, total: ProfileSampleData.totalBadges) == "Zdobyte: 3 z 12")
}
```

- [ ] **Step 2: Uruchom testy – mają nie przejść** (gdzie jest toolchain). Expected: „cannot find 'ProfileStats' in scope”. Bez toolchaina: adnotacja w raporcie.

- [ ] **Step 3: Zaimplementuj `ProfileData.swift`** wg Interfaces (tylko `Foundation`); „dzień/dni” = `polishPlural(n, one: "dzień", few: "dni", many: "dni")`.

- [ ] **Step 4: Uruchom testy – mają przejść** (lub adnotacja o braku toolchaina).

- [ ] **Step 5: Commit**

```bash
git add Lingo/DataModel/ProfileData.swift LingoTests/ProfileDataTests.swift
git commit -m "feat: profile stats and sample data"
```

---

### Task 2: `ProfileView`, trasa i awatar w HomeView

**Files:**
- Create: `Lingo/Views/ProfileView.swift`
- Modify: `Lingo/DataModel/AppRoute.swift`, `Lingo/ContentView.swift` (`navigationDestination`), `Lingo/Views/HomeView.swift` (`header`, `#Preview`)
- Modify: `LingoTests/RouteMappingTests.swift`, `Lingo/README.md`

**Interfaces:**
- Consumes: wszystko z Task 1; `ProgressManager.currentStreak`, `.totalWordsLearned`, `.totalLessonsCompleted`.
- Produces: `case profile(username: String)` w `AppRoute`; `struct ProfileView: View { let username: String }` (`@EnvironmentObject progressManager`).

- [ ] **Step 0: Wzorce UI.** Uruchom `ui-consistency:finding-patterns` dla ekranu z kartami (wzorzec: `HomeView` – nagłówek, `dailyGoalCard`, `CategoryTile`). Pozycje sprzeczne ze spec zapisz w raporcie, nie wdrażaj.

- [ ] **Step 1: Test trasy w `RouteMappingTests.swift`**

```swift
@Test func profileRouteCarriesUsername() {
    #expect(AppRoute.profile(username: "Ola") == .profile(username: "Ola"))
    #expect(AppRoute.profile(username: "Ola") != .profile(username: "Ala"))
}
```

- [ ] **Step 2: `AppRoute`** – dodaj `case profile(username: String)` (z komentarzem `///`); `route(for:)` bez zmian.

- [ ] **Step 3: `ProfileView`** w `ScrollView`, tło `lingoBackground`, `navigationTitle("Profil")` inline:
- nagłówek: `Image("profile-avatar")` 72 pt w kółku, `username` (bold), `ProfileSampleData.levelText`, po prawej `Image(systemName: "gearshape")` nieaktywna (`.accessibilityHidden(true)`, bez akcji);
- 3 kafelki z `ProfileStats.tiles(...)` w `HStack` (karta `lingoSurface`, `lingoCardShadow()`, wartość z `.minimumScaleFactor(0.6)` i `.lineLimit(1)`);
- karta wykresu: „Ostatnie 7 dni” + `studyMinutesText` (`lingoAccent`), słupki o wysokości `barRatios × maks. wysokość`, animowane od 0 (0,6 s ease-out, `.delay(0.05 × indeks)`) w `onAppear`, podpisy dni;
- sekcja „Odznaki” + `badgesSummaryText`; zdobyte: obrazek w kółku, zablokowana: `Image(systemName: "lock")` na szarym kółku; pojawianie się `.spring` w `onAppear`;
- `#Preview` z `ProgressManager()` oraz drugi podgląd z `.dynamicTypeSize(.xxxLarge)`.

- [ ] **Step 4: Nawigacja**
- `ContentView`: `case .profile(let username): ProfileView(username: username)`;
- `HomeView.header`: na początku `HStack` `NavigationLink(value: ContentView.Route.profile(username: username))` z `Image("profile-avatar")` 44 pt w kółku, `.buttonStyle(.plain)`, `.accessibilityLabel("Profil")`;
- `#Preview` HomeView: obsłuż `.profile` w `navigationDestination`.

- [ ] **Step 5: README** – „Profil” → `**Profil**` (wykonany; notatki przy statystykach i osiągnięciach już są).

- [ ] **Step 6: Weryfikacja**
- `grep -n "ProgressManager()" Lingo/Views/ProfileView.swift` → tylko w `#Preview`;
- testy `LingoTests` (gdzie jest toolchain) – PASS, w tym `profileRouteCarriesUsername`;
- `ui-consistency:verifying` dla `ProfileView` i zmienionego `HomeView`;
- symulator: awatar → Profil → wstecz, pasek celu w Home bez resetu (Review Focus 3).

- [ ] **Step 7: Commit**

```bash
git add Lingo/Views/ProfileView.swift Lingo/DataModel/AppRoute.swift Lingo/ContentView.swift Lingo/Views/HomeView.swift LingoTests/RouteMappingTests.swift Lingo/README.md
git commit -m "feat: profile screen opened from home avatar"
```

- [ ] **Step 8: Build** – za zgodą użytkownika `git push -u origin profile-screen` i PR do `main` → workflow „iOS build” zielony.
