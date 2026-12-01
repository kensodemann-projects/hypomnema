# PLAN-39 — Show an I'm Stuck prompt while writing

Issue: [#39](https://github.com/kensodemann-projects/hypomnema/issues/39) (open).
Related: [#32](https://github.com/kensodemann-projects/hypomnema/issues/32) (open).

`JournalEditor` in `lib/features/journal/ui/journal_editor.dart` is the editor for a new entry and for an edit. `JournalScreen._openEditor` opens it and `onSubmit` sends subject, mood, text, and private. `FirestoreJournalEntryRepository` writes those fields on `users/{uid}/journalEntries/{id}`. The editor has no I'm Stuck control, and `expectAbsentLaterTasks` in `test/features/journal/ui/journal_editor_test.dart` asserts that the words "I'm Stuck" and "Prompt" are absent. `firestore.rules` already lets any signed-in person read `prompts/{promptId}` and lets no client write there. `test/rules/journal_entries.test.js` covers journal entries only. `make emulators` imports `seed-data`, and that Firestore export has no prompt documents.

**Decisions**

- This task loads the starting list into the emulator seed and into production Firestore for project `kws-hypomnema`.
- Each `prompts/{promptId}` document stores the prompt in a field named `text`.
- When the list cannot be read, is empty, or has no prompt different from the one showing, I'm Stuck shows the floating snackbar `The prompts could not be loaded.` and leaves the editor otherwise unchanged.

**Out of scope**

- An in-app page for managing prompts.
- Renaming the editor titles. They stay `New entry` on phone and `New journal entry` on desktop, including while editing.
- Adding the Lora typeface. The prompt uses the Material text roles below.
- Deleting prompt documents that are not in the starting list.
- The Journal header pill, the Journaling Goal tab, and the Mood Trend tab.

**Contract**

- The button label is `I'm Stuck`.
- The snackbar text is `The prompts could not be loaded.`
- The card label is `PROMPT`.
- Documents live at `prompts/{promptId}` and the prompt string is `text`.
- The starting list includes these six prompts from the journal editor mock-ups:
  - What's something you're looking forward to this week, and why does it matter to you?
  - Describe a small moment from today that you want to remember.
  - What is taking up the most space in your head right now?
  - Who made your day better recently? What did they do?
  - What would you tell yourself from one year ago?
  - What's one thing you've been avoiding, and what's the smallest step toward it?

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/journal/domain/prompt_picker.dart`, then `test/features/journal/domain/prompt_picker_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/journal/data/prompt_repository.dart`, then `test/features/journal/data/prompt_repository_test.dart` |
| 3     | [STEP-003] | complete | `test/rules/journal_entries.test.js` |
| 4     | [STEP-004] | complete | `prompts/starting-prompts.json`, then `scripts/package.json`, `scripts/package-lock.json`, `scripts/load-prompts.mjs`, then `Makefile`, `.gitignore`, `test/prompts/starting_prompts_test.dart`, then the `seed-data/` export |
| 5     | [STEP-005] | complete | `lib/shared/ui/form_fields.dart`, then `test/shared/ui/form_fields_test.dart`, then `lib/features/journal/ui/journal_editor.dart`, `test/features/journal/ui/journal_editor_test.dart`, then `test/helpers/fake_prompt_repository.dart`, `lib/features/journal/ui/journal_screen.dart`, `test/features/journal/ui/journal_screen_test.dart`, then `lib/app/shell.dart`, `lib/app/app.dart`, `lib/main.dart`, `test/app/shell_test.dart`, `test/app/app_test.dart` |

**Commit gate**

The human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Choose a different prompt uniformly

**Status:** complete

**Acceptance criteria:** A choice is uniform among the prompts whose text differs from the one showing. When no such prompt exists, the choice is empty.

**Files**

1. `lib/features/journal/domain/prompt_picker.dart` — the pure choice.
2. `test/features/journal/domain/prompt_picker_test.dart` — the assertions below.

**Change**

Add a top-level function that takes the loaded prompt strings, the prompt currently showing (`null` when none is showing), and `int Function(int exclusiveMax) nextIndex`. Blank strings are not eligible. Every string equal to the current prompt is not eligible. When the eligible list is empty, return null. Otherwise return `eligible[nextIndex(eligible.length)]`, so each remaining prompt is equally likely. The function does not read Firestore and does not store a prompt on a journal entry.

**Spot-check**

```bash
flutter test test/features/journal/domain/prompt_picker_test.dart
```

- With no current prompt, `nextIndex` is called with the full eligible length and the returned index selects that prompt.
- With a current prompt, `nextIndex` is called with the count of the other prompts, and the result is never the current text.
- An empty list, a list of blanks, and a list whose only text is the current prompt all return null.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

## [STEP-002] Read the shared prompt list

**Status:** complete

**Acceptance criteria:** A repository read returns the trimmed `text` of every usable `prompts` document and has no write method.

**Files**

1. `lib/features/journal/data/prompt_repository.dart` — the Firestore read.
2. `test/features/journal/data/prompt_repository_test.dart` — the assertions below, using `FakeFirebaseFirestore` the same way as `test/features/journal/data/journal_entry_repository_test.dart`.

**Change**

Add `PromptRepository` with `Future<List<String>> load()`. `FirestorePromptRepository` takes a `FirebaseFirestore` and reads the `prompts` collection. It keeps a document only when `text` is a string whose trim is not empty, trims that string, and returns the kept strings ordered by document id. It skips any other document. It does not check auth and it does not write. A Firestore error propagates to the caller.

**Spot-check**

```bash
flutter test test/features/journal/data/prompt_repository_test.dart
```

- Documents with a non-empty `text` are returned trimmed, ordered by document id.
- A missing `text`, a non-string `text`, and a blank `text` are omitted.
- An empty collection returns an empty list.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

## [STEP-003] Cover the prompt rules in the emulator tests

**Status:** complete

**Acceptance criteria:** The existing rules test file shows that a signed-in person can read a prompt and cannot write one, and that a signed-out person cannot read or write one. The journal entry cases still pass.

**Files**

1. `test/rules/journal_entries.test.js` — prompt cases in this file, beside the journal entry cases. `test/rules/package.json` already runs this file, so it stays the only rules test file.

**Change**

Leave `firestore.rules` as it is. Seed a `prompts/prompt-001` document `{ text: "..." }` through `testEnv.withSecurityRulesDisabled`, because a client write is denied. Assert that a signed-in person can `get` that document, and that `set`, `update`, and `delete` fail. Assert that a signed-out person cannot `get`, `set`, `update`, or `delete` it. Keep the current journal entry tests in the same file.

**Spot-check**

```bash
npm --prefix test/rules exec -- firebase --config firebase.rules-test.json emulators:exec --only firestore --project kws-hypomnema "npm --prefix test/rules test"
```

- The new prompt cases pass, and the existing journal entry cases pass.
- The Firebase CLI notice that another emulator suite is already running for `kws-hypomnema` may appear. That notice is the one the commit gate allows.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

## [STEP-004] Load the starting prompts into the emulator and production

**Status:** complete

**Acceptance criteria:** The repo holds at least 100 distinct prompts. A fresh `make emulators` imports those documents. Production `prompts` in project `kws-hypomnema` contains the same documents. Running the load again does not delete prompt documents that are absent from the file.

**Files**

1. `prompts/starting-prompts.json` — the starting list.
2. `scripts/package.json` — the script package and its `firebase-admin` dependency.
3. `scripts/package-lock.json` — the lockfile from installing that package.
4. `scripts/load-prompts.mjs` — the emulator and production loader.
5. `Makefile` — the load and verify targets.
6. `.gitignore` — ignore `scripts/node_modules/`.
7. `test/prompts/starting_prompts_test.dart` — the file assertions below.
8. `seed-data/` — the Firestore export produced after the emulator load. `seed-data/auth_export/accounts.json` still contains the existing tester account `ken.sodemann@gmail.com`.

**Change**

Write `prompts/starting-prompts.json` as a JSON array of at least 100 objects, `{ "id", "text" }`, in id order. Ids match `prompt-` plus at least three digits, starting at `prompt-001`, and both ids and texts are unique. Texts are non-empty after trim. Include the six prompts in the contract, and write the rest as distinct journal prompts in that same voice.

Add `scripts/load-prompts.mjs`, using `firebase-admin` from `scripts/package.json`. It reads the JSON and sets `prompts/{id}` to exactly `{ text }` for each object. It does not delete other prompt documents. Clients cannot write prompts, so this script is the privileged write. Without `--production`, it requires `FIRESTORE_EMULATOR_HOST` and exits if that variable is unset. With `--production`, it requires Application Default Credentials for `kws-hypomnema` and exits if `FIRESTORE_EMULATOR_HOST` is set. `--verify` reads `prompts` and exits non-zero unless every id in the file is present with that file's text.

Add these targets:

```makefile
load-prompts:
	npm --prefix scripts exec -- node load-prompts.mjs

load-prompts-production:
	npm --prefix scripts exec -- node load-prompts.mjs --production

load-prompts-verify:
	npm --prefix scripts exec -- node load-prompts.mjs --verify

load-prompts-verify-production:
	npm --prefix scripts exec -- node load-prompts.mjs --verify --production
```

Load the emulator from the existing seed, then export the seed again:

1. Run `make emulators` so the current auth seed is loaded.
2. Run `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 make load-prompts` while those emulators are running.
3. Run `make seed-data` while those same emulators are still running.
4. Stop them, start `make emulators` again, and run `FIRESTORE_EMULATOR_HOST=127.0.0.1:8080 make load-prompts-verify`.
5. Run `make load-prompts-production`, then `make load-prompts-verify-production`, with `FIRESTORE_EMULATOR_HOST` unset.

The Flutter app does not bundle this JSON. The commit gate does not run the load targets.

**Spot-check**

```bash
flutter test test/prompts/starting_prompts_test.dart
```

- The file has at least 100 objects, unique ids, and unique non-empty texts.
- The ids match `prompt-` plus at least three digits and are in order.
- The six contract prompts are present.

**Done when:** The acceptance criteria hold, both verify commands succeed, and the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

## [STEP-005] Show I'm Stuck in the journal editor

**Status:** complete

**Acceptance criteria:** On phone and desktop, in light and dark, I'm Stuck shows one loaded prompt, a later selection shows a different one from the list kept for that editor visit, and that prompt stays visible until the editor is closed. The saved entry does not include it. A selection with no prompt to show leaves the editor otherwise unchanged and shows the contract snackbar. A load that throws keeps no list, and the next tap loads again.

**Files**

1. `lib/shared/ui/form_fields.dart` — an optional trailing widget on the label row.
2. `test/shared/ui/form_fields_test.dart` — the trailing-widget assertion.
3. `lib/features/journal/ui/journal_editor.dart` — the button, the card, and the session.
4. `test/features/journal/ui/journal_editor_test.dart` — the editor assertions, including the open-state helper that today expects I'm Stuck to be absent.
5. `test/helpers/fake_prompt_repository.dart` — the shared fake for the screen, shell, and app tests.
6. `lib/features/journal/ui/journal_screen.dart` — pass the prompt repository into the editor.
7. `test/features/journal/ui/journal_screen_test.dart` — the screen assertions, and `prompts` on every `JournalScreen` in `_pumpJournalScreen`.
8. `lib/app/shell.dart` — accept the prompt repository and pass it to `JournalScreen`.
9. `lib/app/app.dart` — accept the prompt repository and pass it to `Shell`.
10. `lib/main.dart` — construct `FirestorePromptRepository` with `FirebaseFirestore.instance`.
11. `test/app/shell_test.dart` — pass the fake from `pumpShell`.
12. `test/app/app_test.dart` — pass the fake to every `MainApp`.

**Change**

Add an optional trailing widget to `LabeledField` and thread it through `OutlineTextField`. When it is null, the label row stays as it is. When it is set, the label and the trailing widget sit on one row, with the trailing widget after the label.

`JournalEditor` takes `Future<List<String>> Function() loadPrompts` and an optional `Random` that defaults to `Random()`. The shown prompt and the loaded list are held in `_JournalEditorState`. The prompt is not an argument to `onSubmit`. The card is hidden until a prompt is showing. I'm Stuck is a `TextButton` with `Icons.lightbulb` at size 16, the label `I'm Stuck`, and foreground `colorScheme.primary`. It keeps the button label's Material size, weight, height, and letter spacing. Its key is `journal-stuck`. It is the trailing widget of the Journal field, in `_EditorFields`, so the phone page and the desktop dialog use the same control. The first tap loads the prompts and keeps that list for the rest of the editor visit. Later taps pick from the kept list with the step 001 function and `random.nextInt`, and they do not call `loadPrompts` again. A second tap does not start while a load is in progress. A thrown load shows the contract snackbar with `SnackBarBehavior.floating`, keeps no list, and the next tap loads again. An empty eligible set or a null choice shows the same snackbar and leaves the current card in place. A shown choice replaces the card text, and that text stays until the route is popped. Closing the editor drops the kept list.

The card is one widget used by both form factors. Its key is `journal-prompt`. It uses `colorScheme.primaryContainer` and `colorScheme.onPrimaryContainer`, padding `EdgeInsets.symmetric(horizontal: 16, vertical: 14)`, radius 14, and a gap of 12 before a size-24 lightbulb icon. The label `PROMPT` uses `textTheme.labelSmall` with the role's size, weight, height, and letter spacing, colored `onPrimaryContainer` at alpha 0.8. The prompt text uses `textTheme.bodyLarge` with that role's size, weight, height, and letter spacing, italic, colored `onPrimaryContainer`. Its key is `journal-prompt-text`. The card sits below the mood picker and above the journal field.

`JournalScreen` takes a required `PromptRepository` and passes `load` to the editor for both a new entry and an edit. `Shell` and `MainApp` take that repository and pass it through. `FakePromptRepository` lives in `test/helpers/` and defaults to an empty list. Existing screen, shell, and app tests pass that default. Editor tests pass a `loadPrompts` closure. Replace `expectAbsentLaterTasks` so an opened editor finds `journal-stuck` and does not find `journal-prompt`.

**Spot-check**

```bash
flutter test test/shared/ui/form_fields_test.dart test/features/journal/ui/journal_editor_test.dart test/features/journal/ui/journal_screen_test.dart test/app/shell_test.dart test/app/app_test.dart
```

- A trailing widget sits on the label row after the label. A field without one keeps today's label.
- On phone and desktop, in light and dark, the editor opens with I'm Stuck and without the card. The button is on the Journal label row.
- The first selection loads once and shows one prompt in the card, with the contract colors, padding, radius, icon, `PROMPT` label, and italic body. A later selection shows a different prompt from that same list, does not load again, and the card remains.
- Closing the editor and opening it again hides the card until I'm Stuck is selected, and that next selection loads again.
- After a prompt is showing, save still submits only subject, mood, text, and private.
- A failing load shows the contract snackbar, leaves the card as it was, and the next tap loads again. An empty list, and a list with no prompt different from the one showing, each show the snackbar, leave the card as it was, and do not load again on the next tap.
- From the journal screen, I'm Stuck in a new entry and in an edit shows a prompt supplied by the fake repository.

**Done when:** The acceptance criteria hold, and the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.

**Commit:** the commit-gate commands succeed with no warning or error except the emulator-suite notice recorded above.
