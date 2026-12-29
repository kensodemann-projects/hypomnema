# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/119  
Issue: #110 Supply app services with provider  
Scope: resulting diff against `main`, excluding root `PLAN.md`

## Summary

This review covers the provider migration that publishes `AuthService`, `JournalEntryRepository`, `PromptRepository`, and `GoalRepository` from `AppServices`, then reads those instances from the auth gate, login, shell, dashboard, and journal. The composition root is in good shape: Firebase implementations stay in `main`, constructor passing of the four services is gone from the named screens, and widget tests mostly receive the same fakes through `TestAppServices`. Request changes. CLN-001 is complete: `shell.dart` and `login_screen.dart` now put `provider` after `material_ui`, matching the other migrated files. CLN-002 is complete: `UnusedAuthService` lives in `test/helpers/`, `TestAppServices` defaults to it, and the unused journal and dashboard auth stubs are gone. CLN-003 is complete: `_submit` is gone, and `_openEditor` saves through the repository it already reads from context. BLK-001 is complete: dashboard, journal, and phone-entry `build` methods watch `JournalEntryRepository`, rebind in `didChangeDependencies`, and replacement tests cover the dashboard panel and journal list. QST-001 is resolved: this is the first change associated with item 6, and features 7 through 12 had inaccurate statuses. BLK-002 is complete: `TestAppServices` creates omitted fakes once and reuses them across rebuilds, and a dashboard test checks that a default repository stays the same and that a later save still updates the watch.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     3 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     3 |
| 🚨 Critical blockers                       |     2 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     9 |

## Findings

### 🧹 Code cleanup and maintainability

**[CLN-001]**

**Status:** complete

**Issue:** `lib/app/shell.dart` and `lib/features/auth/ui/login_screen.dart` insert `package:provider/provider.dart` in the middle of the `package:hypomnema/...` imports. The other migrated files put `provider` after `material_ui`.

**Suggestion:** Keep package imports alphabetical, matching `dashboard_screen.dart` and `journal_screen.dart`:

```dart
import 'package:hypomnema/shared/ui/confirmation_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
```

**Why:** `flutter analyze` currently passes, but the mixed order makes the new dependency harder to spot and drifts from the rest of the change.

**[CLN-002]**

**Status:** complete

**Issue:** `TestAppServices` requires an `AuthService` even for journal and dashboard tests that never sign in. `test/features/journal/ui/journal_screen_test.dart` adds a fourth copy of `_FakeAuthService`. Similar stubs already live in `app_test.dart`, `shell_test.dart`, and `dashboard_screen_test.dart`.

**Suggestion:** Put one unused-auth fake in `test/helpers/` and reuse it from every test that only needs `TestAppServices` to build. Keep the recording fakes that assert sign-in or sign-out calls next to the tests that need those calls.

```dart
class UnusedAuthService implements AuthService {
  @override
  Stream<bool> get signedIn => const Stream.empty();
  // remaining methods no-op
}
```

**Why:** The workspace rule is to share the same test data from `test/helpers/` instead of copying it. The provider migration made that duplication worse by forcing journal tests to supply auth.

**[CLN-003]**

**Status:** complete

**Issue:** `_JournalScreenState._submit` now takes a `JournalEntryRepository` argument, while `_saveChange`, `_openEditor`, and `_toggleEntryPrivacy` read the repository from context at the call site. The extra parameter is leftover threading from the constructor era.

**Suggestion:** Read the repository inside `_submit`, the same way `_saveChange` reads `GoalRepository`:

```dart
Future<void> _submit({
  required String subject,
  required int mood,
  required String text,
  required bool private,
}) async {
  final repository = context.read<JournalEntryRepository>();
  await repository.save(
    subject: subject,
    mood: mood,
    text: text,
    private: private,
  );
}
```

**Why:** One lookup style is easier to follow, and event handlers are the documented place for `context.read`.

**Documentation:** https://pub.dev/documentation/provider/latest/provider/ReadContext/read.html

### ✅ Positive feedback

**[POS-001]**

**Issue:** The four services needed a single composition root before later goal screens can read them.

**Suggestion:** `AppServices` wraps `MainApp` in `main`, constructs the Firebase implementations only there, and publishes each service with `Provider.value`. `MainApp` now takes only `versionLabel`. That matches the issue: later screens can read auth, journal entries, prompts, and goals without constructor passing.

**Why:** Keeping construction in `main` and publication in `app/` leaves feature widgets free of Firebase setup.

**[POS-002]**

**Issue:** Event-driven reads need the current service without rebuilding the whole screen.

**Suggestion:** Sign-in, sign-out, journal save, privacy toggle, and goal save call `context.read` inside the handler. That is the right provider API for one-shot work.

**Why:** Handlers stay independent of rebuild policy, and the widgets no longer carry unused service fields.

**Documentation:** https://pub.dev/documentation/provider/latest/provider/ReadContext/read.html

**[POS-003]**

**Issue:** Widget tests had to keep using the existing fakes after constructor arguments disappeared.

**Suggestion:** `TestAppServices` reuses `AppServices`, and the screen tests wrap `MaterialApp` with that helper. Phone entry routes still sit under the provider because the helper is outside `MaterialApp`.

**Why:** Tests keep the same fakes and the same phone and desktop coverage, which is what the issue asked for.

### 🚨 Critical blockers

**[BLK-001]**

**Status:** complete

**Issue:** Dashboard, journal, and phone-entry watches rebind in `didChangeDependencies` with `context.read<JournalEntryRepository>()`. `read` does not subscribe, so a later repository instance does not call `didChangeDependencies` or rebuild those states. The previous code rebound in `didUpdateWidget` when the constructor repository changed. A probe that pumped `DashboardScreen` with repository A, then repository B seeded with one entry, still showed `0 of 1`. The pull request description says watches rebind when the provided repository instance changes; that path does not run.

**Suggestion:** Subscribe to the repository, then rebind when the instance changes. `context.watch` is documented for `build`. One workable pattern:

```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  _syncWatch(context.read<JournalEntryRepository>());
}

@override
Widget build(BuildContext context) {
  context.watch<JournalEntryRepository>();
  // existing layout
}

void _syncWatch(JournalEntryRepository repository) {
  if (_watchedRepository == repository) {
    return;
  }
  _watchedRepository = repository;
  _subscription?.cancel();
  _cachedEntries = null;
  _watchFailed = false;
  _reportedWatchError = false;
  _listenEntries(repository);
}
```

Apply the same subscription in `_DashboardScreenState`, `_JournalScreenState`, and `_PhoneEntryScreenState`. Add a widget test that replaces the provided repository and expects the list or panel to follow the new instance.

**Why:** Without a subscription, the rebind logic is dead code. Writes use `context.read` at tap time, so a screen can save to the new repository while the list still listens to the old one. Production `main` currently creates the Firebase repositories once, so the live app stays consistent until something rebuilds `AppServices` with new instances. Tests and later tracking-entry work should not depend on that accident.

**Documentation:**
- https://pub.dev/documentation/provider/latest/provider/ReadContext/read.html
- https://pub.dev/documentation/provider/latest/provider/WatchContext/watch.html
- https://api.flutter.dev/flutter/widgets/State/didChangeDependencies.html

**[BLK-002]**

**Status:** complete

**Issue:** `TestAppServices.build` creates `FakeJournalEntryRepository()`, `FakePromptRepository()`, and `FakeGoalRepository()` whenever the caller omits those arguments. `test/app/app_test.dart` does that in `_mainAppTree`. The existing test `when MainApp rebuilds with the same auth service` pumps that tree twice. Each pump installs new default fakes. Because of [BLK-001], the dashboard keeps watching the first fake. A probe that saved through the repository found after the second pump left the panel at `0 of 1`.

**Suggestion:** Create omitted fakes once and reuse them for the lifetime of the helper:

```dart
class TestAppServices extends StatefulWidget {
  // same constructor fields
}

class _TestAppServicesState extends State<TestAppServices> {
  late final JournalEntryRepository _journalEntries =
      widget.journalEntries ?? FakeJournalEntryRepository();
  late final PromptRepository _prompts =
      widget.prompts ?? FakePromptRepository();
  late final GoalRepository _goals = widget.goals ?? FakeGoalRepository();

  @override
  Widget build(BuildContext context) {
    return AppServices(
      authService: widget.authService,
      journalEntries: widget.journalEntries ?? _journalEntries,
      prompts: widget.prompts ?? _prompts,
      goals: widget.goals ?? _goals,
      child: widget.child,
    );
  }
}
```

Callers that need a specific fake should keep passing it, as the journal and dashboard pumps already do for entries.

**Why:** Default fakes allocated in `build` change identity on every rebuild. That used to be visible because screens compared constructor repositories. After this change, the identity change is silent and can split watches from writes. Stable defaults keep the rebuild test honest and match production, where `main` creates each service once.

### 💭 Questions for discussion

**[QST-001]**

**Status:** resolved

**Issue:** The resulting diff also updates `HIGH_LEVEL_PLAN.md`: feature 6 moves to In progress, and features 7 through 12 change from Ready for planning to Ready for development. Issue #110 asks only for provider wiring.

**Suggestion:** Confirm whether that status rename belongs on this branch or on a separate planning change. If it stays, the In progress mark for feature 6 is enough to show that work has started.

**Why:** Reviewers can then treat the provider diff on its own, and the plan wording change can be accepted or moved without blocking the service migration.

**Resolution:** The status change belongs on this branch. This is the first change associated with item 6, and features 7 through 12 had inaccurate statuses.
