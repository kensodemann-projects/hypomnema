# PLAN-110 — Supply app services with provider

Issue: [#110](https://github.com/kensodemann-projects/hypomnema/issues/110) (OPEN). Related to [#102](https://github.com/kensodemann-projects/hypomnema/issues/102). Parent feature: [#102](https://github.com/kensodemann-projects/hypomnema/issues/102).

`main` builds `FirebaseAuthService`, `FirestoreJournalEntryRepository`, `FirestorePromptRepository`, and `FirestoreGoalRepository`, then passes those four objects into `MainApp`. `MainApp`, `_AuthGate`, and `_SignedInShell` in `lib/app/app.dart` pass them onward. `_AuthGate` reads `AuthService.signedIn` and shows `LoginScreen` or `_SignedInShell`. `_SignedInShell` calls `GoalRepository.ensureJournalingGoal`, then builds `Shell`. `Shell` passes `AuthService` into sign-out, `JournalEntryRepository` and `PromptRepository` into `DashboardScreen`, and those two plus `GoalRepository` into `JournalScreen`. `JournalScreen` also passes `JournalEntryRepository` into `_PhoneEntryScreen`. `LoginScreen` takes `AuthService`. `pubspec.yaml` has no `provider` dependency. Tests construct `MainApp`, `LoginScreen`, `Shell`, `DashboardScreen`, and `JournalScreen` with fakes through those constructors.

**Decisions**

- `lib/app/app_services.dart` owns `AppServices`, a `MultiProvider` that publishes `AuthService`, `JournalEntryRepository`, `PromptRepository`, and `GoalRepository` with `Provider.value`. `main` and the tests wrap the tree with that widget so dialogs and pushed routes inherit the same instances.
- `main` constructs the four Firestore and Firebase implementations, wraps `MainApp` in `AppServices`, and passes only `versionLabel` into `MainApp`.
- Screens read a service with `context.read`. These four types do not notify, so the widgets do not `watch` them.
- `LoginScreen` drops `authService` and keeps `versionLabel`. `Shell` drops `authService`, `journalEntries`, `prompts`, and `goals`, and keeps `goal`, `goalFailed`, `onGoalChanged`, and `clock`. `DashboardScreen` drops `journalEntries` and `prompts`, and keeps `goal`, `goalFailed`, `onOpenJournal`, and `clock`. `JournalScreen` drops `repository`, `prompts`, and `goals`, and keeps `goal`, `goalFailed`, `onGoalChanged`, and `clock`. `_PhoneEntryScreen` drops `repository` and reads `JournalEntryRepository` from context.
- `JournalScreen` always uses the provided `GoalRepository`. Save change no longer depends on a nullable `goals` argument. Production `Shell` already always passed `goals`.
- When `DashboardScreen` or `JournalScreen` sees a different `JournalEntryRepository` instance in `didChangeDependencies`, it cancels the current watch and listens again, matching today's `didUpdateWidget` identity check.
- `test/helpers/app_services.dart` wraps a child in `AppServices`. It requires `authService` and defaults the other three arguments to the existing fake repositories. Pump helpers in more than one test file use it.
- `JournalEditor` keeps its `onSubmit` and `loadPrompts` callbacks. Those callbacks already close over the repository and prompt loader.

**Out of scope**

- The tracking-entries repository. It is supplied the same way when that data layer lands.
- Goal screens, Add Goal, and other feature 6 UI from #102.
- `HIGH_LEVEL_PLAN.md`, Firestore rules, and the journal editor's callback API.

## Contract

- `provider` supplies `AuthService`, `JournalEntryRepository`, `PromptRepository`, and `GoalRepository` to signed-in and signed-out screens.
- `MainApp`, `LoginScreen`, `Shell`, `DashboardScreen`, `JournalScreen`, and `_PhoneEntryScreen` take none of those four objects as constructor arguments.
- Sign-in, the journal, the dashboard, and the journaling goal keep their current phone, desktop, light, and dark behavior.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `pubspec.yaml`, then `pubspec.lock`, then `lib/app/app_services.dart`, then `lib/main.dart`, then `lib/app/app.dart`, then `lib/features/auth/ui/login_screen.dart`, then `test/helpers/app_services.dart`, then `test/app/app_test.dart`, then `test/features/auth/ui/login_screen_test.dart` |
| 2     | [STEP-002] | complete | `lib/app/shell.dart`, then `lib/app/dashboard_screen.dart`, then `test/app/shell_test.dart`, then `test/app/dashboard_screen_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/journal/ui/journal_screen.dart`, then `lib/app/shell.dart`, then `test/features/journal/ui/journal_screen_test.dart` |

**Commit gate** — the agent commits each implementation step after the gate succeeds. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Provide the four services above the app

**Status:** complete

**Acceptance criteria:** `provider` is a dependency. `main` publishes the four services with `AppServices` and constructs `MainApp` with `versionLabel` only. `_AuthGate`, `_SignedInShell`, and `LoginScreen` read those services from context. Sign-in, a restored session, sign-out, and journaling-goal ensure still work. `test/app/app_test.dart` and `test/features/auth/ui/login_screen_test.dart` supply the same fakes through `AppServices`.

**Files**

1. `pubspec.yaml` — add `provider`.
2. `pubspec.lock` — lock the new package.
3. `lib/app/app_services.dart` — `AppServices`.
4. `lib/main.dart` — construct the four services, wrap `MainApp`.
5. `lib/app/app.dart` — drop the four constructor arguments; read them from context. `_SignedInShell` still passes them into `Shell`.
6. `lib/features/auth/ui/login_screen.dart` — drop `authService`; keep `versionLabel`.
7. `test/helpers/app_services.dart` — wrap a child with `AppServices` and default fakes.
8. `test/app/app_test.dart` — pump `MainApp` under the helper.
9. `test/features/auth/ui/login_screen_test.dart` — pump `LoginScreen` under the helper.

**Change**

Add `provider` to `pubspec.yaml` and run `flutter pub get`.

Create `AppServices` in `lib/app/app_services.dart`. It takes the four services and a child, and returns a `MultiProvider` of `Provider<AuthService>.value`, `Provider<JournalEntryRepository>.value`, `Provider<PromptRepository>.value`, and `Provider<GoalRepository>.value`.

In `main`, keep the current Firebase setup and the four Firestore and Firebase constructors. Call `runApp` with `AppServices` wrapping `MainApp(versionLabel: ...)`.

`MainApp` keeps `versionLabel` only. `_AuthGate` reads `context.read<AuthService>()` for `signedIn` and builds `LoginScreen(versionLabel: versionLabel)` when signed out. `_SignedInShell` reads `context.read<GoalRepository>()` in `_ensureJournalingGoal` and still constructs `Shell` with the four services it reads from context, plus the loaded goal. `LoginScreen` reads `context.read<AuthService>()` for sign-in and password reset.

Add `test/helpers/app_services.dart` with a wrapper that builds `AppServices`. It requires `authService`. Omitted `journalEntries`, `prompts`, and `goals` become `FakeJournalEntryRepository`, `FakePromptRepository`, and `FakeGoalRepository`. Wrap `MaterialApp` (or `MainApp`) so the providers sit above the navigator.

Update every `MainApp(...)` pump in `test/app/app_test.dart` to wrap with that helper and the same fakes the test already builds, including `ThrowingGoalRepository` and the rebuild that reuses one `_FakeAuthService`. Update `pumpLoginScreen` to wrap `MaterialApp` with the helper and the test's `AuthService`.

**Spot-check**

```bash
flutter test test/app/app_test.dart test/features/auth/ui/login_screen_test.dart
```

- A signed-out `MainApp` shows the login form and `v0.1.1`. A successful sign-in shows the phone shell and calls `ensureJournalingGoal` once.
- A restored session shows the shell. Sign-out returns to login. A failed ensure still shows the shell.
- Login tests still cover validation, failed sign-in, and password reset with the recording auth fake.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Read services in the shell and dashboard

**Status:** complete

**Acceptance criteria:** `Shell` and `DashboardScreen` take none of the four services as constructor arguments. Sign-out, the dashboard journaling panel, write-from-dashboard, and a saved goal change still work on phone and desktop. Shell and dashboard tests supply the same fakes through `AppServices`.

**Files**

1. `lib/app/shell.dart` — drop the four service constructor arguments; read `AuthService` for sign-out. Stop passing repositories into `DashboardScreen`. Keep passing the journal repositories into `JournalScreen` until [STEP-003].
2. `lib/app/dashboard_screen.dart` — drop `journalEntries` and `prompts`; read them from context.
3. `test/app/shell_test.dart` — pump `Shell` under the helper.
4. `test/app/dashboard_screen_test.dart` — pump `DashboardScreen` and the goal-change `Shell` under the helper.

**Change**

`Shell` keeps `goal`, `goalFailed`, `onGoalChanged`, and `clock`. `_signOut` reads `context.read<AuthService>()`. The dashboard destination constructs `DashboardScreen` without repository arguments. The journal destination still constructs `JournalScreen` with `repository`, `prompts`, and `goals`, using the instances `Shell` reads from context. `JournalScreen` keeps that constructor until [STEP-003].

`DashboardScreen` reads `context.read<JournalEntryRepository>()` and `context.read<PromptRepository>()`. `_listenEntries`, save, and `loadPrompts` use those reads. In `didChangeDependencies`, if the provided `JournalEntryRepository` is a different instance from the one currently watched, cancel and listen again.

Update `pumpShell` and the goal-change `Shell` pump in `test/app/shell_test.dart` to wrap `MaterialApp` with the helper, passing the test's auth fake, journal fake, and goal fake. Update `_pumpDashboard`, the held-watch pump, and the goal-change `Shell` pump in `test/app/dashboard_screen_test.dart` the same way.

**Spot-check**

```bash
flutter test test/app/shell_test.dart test/app/dashboard_screen_test.dart
```

- Phone and desktop shells still show Dashboard, Journal, and Archive, and sign-out still asks for confirmation.
- The empty dashboard, today's entry, a failed watch, and a held watch still match the current dashboard tests.
- Saving a journaling-goal change still updates the dashboard panel.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Read services in the journal

**Status:** complete

**Acceptance criteria:** `JournalScreen` and `_PhoneEntryScreen` take none of the four services as constructor arguments. `Shell` constructs `JournalScreen` without repository arguments. Journal listing, writing, privacy, prompts, and journaling-goal save still work on phone and desktop. Journal tests supply the same fakes through `AppServices`.

**Files**

1. `lib/features/journal/ui/journal_screen.dart` — drop `repository`, `prompts`, and `goals`; read them from context. `_PhoneEntryScreen` drops `repository`.
2. `lib/app/shell.dart` — construct `JournalScreen` without repository arguments.
3. `test/features/journal/ui/journal_screen_test.dart` — pump `JournalScreen` under the helper.

**Change**

`JournalScreen` keeps `goal`, `goalFailed`, `onGoalChanged`, and `clock`. Watch, save, update, privacy, and prompt loading read `JournalEntryRepository` and `PromptRepository` from context. Goal save reads `GoalRepository` from context. `_canSave` no longer checks a nullable `goals` field. `_PhoneEntryScreen` reads `JournalEntryRepository` from context for its watch and privacy update. In `didChangeDependencies`, if the provided `JournalEntryRepository` is a different instance from the one currently watched, cancel and listen again, and reset the same selection and reveal state that today's repository-identity branch resets.

`Shell` builds `JournalScreen` with `goal`, `goalFailed`, `onGoalChanged`, and `clock` only.

Update `_pumpJournalScreen` and the two goal-save pumps that construct `JournalScreen` directly so `MaterialApp` is wrapped with the helper. Pass the test's journal fake, prompt fake, and goal fake. Tests that currently omit `goals` receive the helper's default `FakeGoalRepository`.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart test/app/shell_test.dart test/app/app_test.dart
```

- Empty journal, seeded entries, write, privacy, and prompt flows still match the current journal tests.
- Goal save, failed save, and history markers still match the current goal-tab tests.
- Opening Journal from the shell still shows the journal on phone and desktop.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
