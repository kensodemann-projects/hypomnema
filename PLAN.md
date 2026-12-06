# PLAN-70 — Journal text field scrolls

Issue: [#70](https://github.com/kensodemann-projects/hypomnema/issues/70) (open).

`_EditorFields.build` in `lib/features/journal/ui/journal_editor.dart` builds the Journal field as an `OutlineTextField` with key `journal-text`, `minHeight` 220 on phone and 260 on desktop, and `minLines` 8 on phone and 9 on desktop. `OutlineTextField.build` in `lib/shared/ui/form_fields.dart` treats a set `minLines` as multiline and passes `maxLines: null`. Its decoration constraints only set `minHeight`. A null `maxLines` lets that field grow with its text. `expectJournalText` in `test/features/journal/ui/journal_editor_test.dart` asserts `maxLines` is null and the height is at least that minimum. The Subject field on the same form stays `maxLines` 1.

## Out of scope

- The Subject field.
- The form scroll around the fields: the phone `SingleChildScrollView` and the desktop `ListView`, both keyed `journal-form`.
- The login screen's `OutlineTextField`s, which do not pass `minLines`.
- The journal editor mock markup.

## File order

| Order | Step       | Status | Files                                                                                      |
| ----- | ---------- | ------ | ------------------------------------------------------------------------------------------ |
| 1     | [STEP-001] |        | `lib/shared/ui/form_fields.dart`, then `test/features/journal/ui/journal_editor_test.dart` |

## Commit gate

The human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Keep the Journal field at its open height

**Status:**

**Acceptance criteria:** On phone and desktop, the Journal field's height after more lines than fit equals its height when the editor opens, and the field scrolls. The Subject field stays one line.

**Files**

1. `lib/shared/ui/form_fields.dart` — a multiline field uses `maxLines` equal to `minLines`.
2. `test/features/journal/ui/journal_editor_test.dart` — the Journal field contract expects that fixed line count, a stable height, and a scroll extent.

**Change**

In `OutlineTextField.build`, when `minLines` is set, pass that same value as `maxLines`. Leave the single-line path at `maxLines: 1`. Leave `minHeight`, `keyboardType`, `textInputAction`, and `textAlignVertical` as they are. Do not add a parameter. The Journal editor already passes `minLines` 8 on phone and 9 on desktop and `minHeight` 220 on phone and 260 on desktop, so `journal_editor.dart` stays unchanged.

In `expectJournalText`, take the line count (8 from the phone open tests, 9 from the desktop open tests) and expect `field.minLines` and `field.maxLines` to equal it. Keep the `bodyLarge` role, the hint, `TextInputType.multiline`, `TextInputAction.newline`, `TextAlignVertical.top`, and the height floor (`greaterThanOrEqualTo` 220 on phone and 260 on desktop).

Add two widget tests, both on `AppTheme.light`. Phone uses `Size(kDesktopLayoutMinWidth - 200, 800)`. Desktop uses `Size(kDesktopLayoutMinWidth + 600, 800)`. Each opens the editor, records `tester.getSize` of `journal-text`, enters `List.filled(40, 'line').join('\n')` with `tester.enterText` on that key, pumps, and expects the height to equal the recorded height. Expect the `Scrollable` descendant of `journal-text` to have `maxScrollExtent` greater than 0. The phone form's `SingleChildScrollView` and the desktop form's `ListView` are ancestors of the field, so the finder must be a descendant of `journal-text`.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_editor_test.dart
```

- The open-editor tests pass with `maxLines` equal to `minLines`.
- The new phone and desktop tests pass with a stable height and a positive scroll extent.
- The Subject field tests still expect `maxLines` 1.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`.

**Commit:** the commit-gate commands succeed with no warning or error, except that Firebase CLI notice.
