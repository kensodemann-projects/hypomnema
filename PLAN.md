# PLAN-94 — Keep desktop Journal Editor actions visible

Issue: [#94](https://github.com/kensodemann-projects/hypomnema/issues/94) (OPEN).

On a short desktop window, `_DesktopEditor` in `lib/features/journal/ui/journal_editor.dart` puts the title, Close control, form fields, Cancel, and Save in one `ListView` keyed `journal-form`. When the form is taller than the dialog, that list scrolls as one block, so Cancel and Save leave the viewport. The desktop mock-up in `docs/ui-mockups/desktop/journal-editor.html` already keeps the title row and the action row pinned and scrolls only `.dialog-body`. `_PhoneEditor` already keeps Close and Save in the top bar and scrolls only the form. `test/features/journal/ui/journal_editor_test.dart` opens the desktop editor and asserts that `journal-form` is a `ListView` with `EdgeInsets.all(24)`.

**Decisions**

- Desktop `_DesktopEditor` matches the mock-up: the title and Close stay pinned, only the form body scrolls, and Cancel and Save stay pinned.
- The dialog still shrink-wraps when the form fits. It grows only up to the height left by the current `insetPadding` of 32px vertical.
- Dialog width stays 720. Content padding stays 24. The 16px gaps between the title row, the form body, and the action row stay.
- `journal-form` stays the scrolling form body. On desktop it becomes a `SingleChildScrollView`, matching the phone editor.
- Short-window tests use viewport `Size(kDesktopLayoutMinWidth + 680, 800)`, the issue’s 1280×800 example.

**Out of scope**

- The phone Journal Editor, `_PhoneEditor`, and `docs/ui-mockups/phone/journal-editor.html`.
- The desktop mock-up, already updated in `5654d6b`.
- Other dialogs, including confirmation, Add Goal, and Edit Goal.
- `docs/REQUIREMENTS.md`.

## Contract

- On a short desktop window, `New journal entry`, Close, Cancel, and Save stay on screen.
- Scrolling `journal-form` moves the form fields. The title, Close, Cancel, and Save keep the same positions.
- When the form is taller than the dialog, `journal-form` can scroll.
- The phone Journal Editor still uses the Close and Save top bar and a scrolling `journal-form`.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/journal/ui/journal_editor.dart`, then `test/features/journal/ui/journal_editor_test.dart` |

**Commit gate** — the agent commits each implementation step after the gate succeeds. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Pin the desktop Journal Editor title and actions

**Status:** complete

**Acceptance criteria:** On a short desktop window, the Journal Editor title and Close control stay visible. Cancel and Save stay visible without scrolling the whole dialog. Only the form body scrolls when the form is taller than the dialog. The phone Journal Editor is unchanged.

**Files**

1. `lib/features/journal/ui/journal_editor.dart` — `_DesktopEditor` pins the title row and the action row and scrolls only the form body.
2. `test/features/journal/ui/journal_editor_test.dart` — short-window pinned chrome, form-body scrolling, and the updated desktop `journal-form` contract.

**Change**

In `_DesktopEditor.build`, keep the `Dialog`, `LayoutBuilder`, 720 width, 28px corners, surface color, and `insetPadding`. Replace the single `ListView` with a height-bounded column:

- Constrain the child to `maxWidth` and `minWidth` of `min(720, constraints.maxWidth)` and to `maxHeight` of `constraints.maxHeight`.
- Pad the content with `EdgeInsets.all(24)`.
- Use a `Column` with `mainAxisSize: MainAxisSize.min` and `crossAxisAlignment: CrossAxisAlignment.stretch`.
- Keep the current title row (`New journal entry`, the date note, and `_CloseButton` at 36).
- Keep the 16px gap, then a `Flexible` `SingleChildScrollView` keyed `journal-form` whose child is `fields`.
- Keep the 16px gap, then the current `journal-actions` row with Cancel and Save.

The title row and the action row stay outside the scroll view. When the form is shorter than the available height, the dialog still sizes to its content. When the form is taller, only `journal-form` scrolls. Leave `_PhoneEditor`, `_EditorFields`, and `openJournalEditor` as they are.

In `test/features/journal/ui/journal_editor_test.dart`:

- In the desktop contract test, stop expecting `journal-form` to be a `ListView` with `EdgeInsets.all(24)`. Expect a `SingleChildScrollView`. Assert that the dialog content still uses 24px padding, for example by comparing the title’s left inset and the action row’s right inset to the dialog material.
- Add a desktop case at `Size(kDesktopLayoutMinWidth + 680, 800)`. Assert that `New journal entry`, `journal-close`, `journal-cancel`, and `journal-save` are inside the viewport. Record those four rects. Scroll `journal-form` and assert that `journal-form` has `maxScrollExtent` greater than 0, that a form field such as `journal-private` moved, and that the four recorded rects are unchanged.
- Keep the phone contract test’s `SingleChildScrollView` `journal-form` assertions. Desktop tests that tap form controls on an 800-tall viewport scroll `journal-form` when the control is off screen.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_editor_test.dart
```

- At `kDesktopLayoutMinWidth + 680` by 800, the title, Close, Cancel, and Save stay on screen and keep their positions after `journal-form` scrolls.
- `journal-form` on desktop is a `SingleChildScrollView` and can scroll when the form is taller than the dialog.
- The phone editor still shows Close and Save in the top bar and still scrolls `journal-form`.
- Existing save, cancel, close, Private, prompt, and focus tests still pass.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
