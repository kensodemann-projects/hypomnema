# PLAN-49 — Journal rows, detail mood, and mood picker accessibility

Issue: [#49](https://github.com/kensodemann-projects/hypomnema/issues/49) (open).

A journal list row is an `InkWell` in `_JournalEntryRow` (`lib/features/journal/ui/journal_entry_list.dart`). The visible title, the `journalRowWhen` line, and the `MoodSwatch` digit are separate semantics nodes, and the painted selection is not exposed as selected. Desktop passes `selectedId` from `_desktopListPane` in `lib/features/journal/ui/journal_screen.dart`. The phone list does not. The first row of `JournalEntryDetail` (`lib/features/journal/ui/journal_entry_detail.dart`) shows a large `MoodSwatch` whose digit is announced by itself, next to a separate when line and subject. `MoodPicker` (`lib/features/journal/ui/mood_picker.dart`) is a row of `GestureDetector`s with no focus node, so Tab from Subject in `JournalEditor` skips it. Arrow keys do not move inside the picker, and a focused mood that is not selected has no ring.

## Decisions

- A private list row's button name starts with the visible title `Private entry`. The hidden subject stays hidden. The lock icon is not its own semantics node.
- The list button label is `{title}, {journalRowWhen(entry, now)}, Mood {n}`, with a comma and a space between the three parts. `title` is `entry.subject`, or `Private entry` when `entry.private`.
- Desktop rows set semantics `selected` from `selectedId`: `true` on the matching row and `false` on the others. The phone list leaves `selectedId` null, so its rows leave `selected` unset.
- The detail announcement is a display-only label, `Mood {n}`, on that first-row swatch. `MoodSwatch` keeps painting the digit and does not add a label of its own.
- Arrow keys move focus inside the picker and leave the selected mood unchanged. Movement wraps from 1 to 5 and from 5 to 1. Space calls `onChanged` with the focused mood. Space on the mood that is already selected leaves the value in place and does not call `onChanged`.
- A tap selects that mood and moves keyboard focus to it.
- Each picker option is named with the digit, then a space and `Awful` or `Great` when that caption is shown: `1 Awful`, `2`, `3`, `4`, `5 Great`.
- The picker is one `SemanticsRole.radioGroup`. Each option sets `checked` and `inMutuallyExclusiveGroup`. Options do not set `selected`. The checked radio is what a screen reader announces as selected. Key handling lives in `MoodPicker`. Flutter's `RadioGroup` changes the value on an arrow key, and this picker keeps the value until Space or a tap.
- The focus ring uses the selection ring's shape: the same `BorderRadius.circular(12)` decoration, blur 0, and the same two-shadow stack. The outer shadow is `colorScheme.onSurface` at alpha 0.38 with `spreadRadius` 4. The inner shadow is `colorScheme.surface` with `spreadRadius` 3. That leaves a 1px ring and the same 3px gap as the 2px selection ring. A selected mood keeps only the existing selection ring, whether or not it is focused. Focus does not change the 1.1 scale.

## Out of scope

- `REFACTOR.md`, including the QST-002 note.
- Week-heading announcements.
- `MoodSwatch` sizes, fills, and digit text styles, and the existing selection ring.
- Editor field order and the I'm Stuck button.
- Phone list selection in `journal_screen.dart`. The phone list stays without a selected row.
- Making the detail swatch tappable.
- Mood trend screens.

## Announcement

With the journal clock at `DateTime(2026, 11, 14, 12)` and the seeded entries in `journal_screen_test.dart`:

- The Early run row (`mood` 4, `2026-11-14T08:02:00`) is `Early run, Today · 8:02 AM, Mood 4`.
- The private row (`mood` 2, `2026-11-12T22:15:00`) is `Private entry, Thu, Nov 12 · 10:15 PM, Mood 2`.
- That detail's first-row swatch is `Mood 4` for Early run and `Mood 2` for the private entry.
- Picker options are `1 Awful`, `2`, `3`, `4`, and `5 Great`.

A test whose clock differs builds the when segment with `journalRowWhen`.

## File order

| Order | Step       | Status | Files                                                                                          |
| ----- | ---------- | ------ | ---------------------------------------------------------------------------------------------- |
| 1     | [STEP-001] | complete | `lib/features/journal/ui/journal_entry_list.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/journal/ui/journal_entry_detail.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/journal/ui/mood_picker.dart`, then `test/features/journal/ui/mood_picker_test.dart`, then `test/features/journal/ui/journal_editor_test.dart` |

## Commit gate

The human commits. A spot-check does not replace the gate. Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

```bash
make web
make check
```

## [STEP-001] Announce each journal list row as one button

**Status:** complete

**Acceptance criteria:** A screen reader announces each list row as one button: the visible title, then the `journalRowWhen` text, then `Mood` and the number. The swatch digit is not announced again. On desktop, the selected row is marked selected and the other rows are marked not selected. Phone rows are not marked selected. Tapping a row still opens it.

**Files**

1. `lib/features/journal/ui/journal_entry_list.dart` — one button semantics node per row.
2. `test/features/journal/ui/journal_screen_test.dart` — phone and desktop announcements, and desktop selected state.

**Change**

Wrap each `_JournalEntryRow` in one `Semantics` node with `button: true`, `excludeSemantics: true`, and the same `onTap` as the `InkWell`. Keep the `journal-entry-${id}` key on the `InkWell` so existing taps still find it.

The label is `'$title, ${journalRowWhen(entry, now)}, Mood ${entry.mood}'`. `title` is `_privateLabel` when `entry.private`, and `entry.subject` otherwise. Week headings stay outside that node.

Pass selection into the row as `bool?`: `null` when `selectedId` is null, `true` when `entry.id == selectedId`, and `false` for the other rows of a list that has a `selectedId`. Set `Semantics.selected` from that value, and omit it when the value is null. Leave the painted selection as it is (`entry.id == selectedId`). Do not change `journal_screen.dart`. The desktop pane already passes `selectedId`. The phone pane already omits it.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart
```

- With `tester.ensureSemantics()`, `getSemantics` on `journal-entry-today` and `journal-entry-private` returns one button each. At clock `DateTime(2026, 11, 14, 12)`, the labels are `Early run, Today · 8:02 AM, Mood 4` and `Private entry, Thu, Nov 12 · 10:15 PM, Mood 2`. The subject, the when line, and the bare digit are not separate semantics nodes for that row.
- On the desktop size `kDesktopLayoutMinWidth + 400`, the reconciled selected row (`today` on the seeded list) has `flagsCollection.isSelected` `Tristate.isTrue`. The other seeded rows have `Tristate.isFalse`.
- On the phone size `kDesktopLayoutMinWidth - 200`, every seeded row has `flagsCollection.isSelected` `Tristate.none`.
- Existing tap tests still open the entry.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.

## [STEP-002] Announce the detail mood as Mood and the number

**Status:** complete

**Acceptance criteria:** On the entry detail, the first-row swatch is announced as `Mood` and the number, as in `Mood 3`. The when line and the subject stay separate. The swatch stays display-only.

**Files**

1. `lib/features/journal/ui/journal_entry_detail.dart` — a display-only label on the first-row swatch.
2. `test/features/journal/ui/journal_screen_test.dart` — phone and desktop detail announcements.

**Change**

Wrap the `MoodSwatch` in the first `Row` of `JournalEntryDetail` in `Semantics` with `label: 'Mood ${entry.mood}'` and `excludeSemantics: true`. Do not set `button`, `onTap`, `checked`, or `selected`. Leave the when `Text` and `_headline` as sibling text. This covers a public entry, a covered private entry, and a revealed private entry. The label is the mood number in every case.

**Spot-check**

```bash
flutter test test/features/journal/ui/journal_screen_test.dart
```

- On phone (`kDesktopLayoutMinWidth - 200`) and desktop (`kDesktopLayoutMinWidth + 400`), `getSemantics` for the detail swatch of Early run is a node labeled `Mood 4`. It is not a button and has no tap action. The when line and `journal-detail-subject` remain their own semantics nodes.
- The covered private entry's swatch is `Mood 2`. Its `Private entry` headline stays a separate node.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.

## [STEP-003] Make the mood picker one radio group

**Status:** complete

**Acceptance criteria:** On phone and desktop, Tab and Shift+Tab move into and out of the mood picker as one group. Focus lands on the selected mood, or on mood 1 when none is selected. Unselected moods are not tab stops. Left and up move to the previous mood. Right and down move to the next mood. Movement wraps. Space selects the focused mood and leaves an already selected mood selected. Tapping a mood still selects it. A screen reader announces the mood number, then `Awful` or `Great` when that word is shown, and announces the selected mood as selected. A focused, unselected mood shows the thinner, lighter ring. A selected mood keeps the existing selection ring.

**Files**

1. `lib/features/journal/ui/mood_picker.dart` — radio-group semantics, roving focus, keys, and the focus ring.
2. `test/features/journal/ui/mood_picker_test.dart` — keys, semantics, tap, and the focus ring at both widths.
3. `test/features/journal/ui/journal_editor_test.dart` — Tab from Subject lands in the picker on phone and desktop.

**Change**

Make `MoodPicker` a `StatefulWidget`. Keep the `value` and `onChanged` constructor and its 1-through-5 check. Hold five `FocusNode`s, disposed with the state, and a roving mood. Start the roving mood at `value ?? 1`. When every option has lost focus, set it back to `widget.value ?? 1`. When `value` changes while the group is unfocused, do the same. While an option is focused, keep the roving mood on that option.

Wrap the options in `Semantics` with `container: true`, `explicitChildNodes: true`, and `role: SemanticsRole.radioGroup`, then a `FocusTraversalGroup`. Give each option its own `Semantics` node with `container: true`, `excludeSemantics: true`, `checked: value == mood`, `inMutuallyExclusiveGroup: true`, and `onTap` that selects that mood. The label is `'$mood Awful'` for 1, `'$mood Great'` for 5, and `'$mood'` otherwise. Put a `Focus` on the option with `skipTraversal: mood != roving`. Keep the `mood-option-$mood` key on the `GestureDetector`.

Handle keys with `Shortcuts` inside the picker, so they apply only while an option is focused:

- Arrow left and arrow up move the roving mood to the previous one, wrapping from 1 to 5, and request focus there. Leave `value` unchanged.
- Arrow right and arrow down move to the next one, wrapping from 5 to 1, the same way.
- Space calls `onChanged` with the focused mood. When that mood is already `value`, skip `onChanged`.

A tap calls `onChanged` when the tapped mood is not `value`, and requests focus on that option so the roving mood follows the pointer.

On the option's outer `DecoratedBox`, keep the selection ring and the 1.1 scale when `value == mood`. When the option's `FocusNode` has focus and the mood is not selected, show the focus ring from Decisions and leave the scale at 1. Otherwise leave `boxShadow` null.

Do not change `journal_editor.dart`. The picker already sits between Subject and Journal. The I'm Stuck button stays where it is.

**Spot-check**

```bash
flutter test test/features/journal/ui/mood_picker_test.dart test/features/journal/ui/journal_editor_test.dart
```

- At `kDesktopLayoutMinWidth - 200` and `kDesktopLayoutMinWidth + 1`, Tab from a focusable control before the picker lands on the selected mood, or on mood 1 when `value` is null. The other four options have `skipTraversal` true. The next Tab leaves the picker. Shift+Tab from a following control returns to that same option.
- With `value` 4, arrow right moves focus to 5 and does not call `onChanged`. Mood 4 keeps the selection ring (`onSurface`, spread 5, then `surface`, spread 3). Mood 5 shows the focus ring (`onSurface` at alpha 0.38, spread 4, then `surface`, spread 3) in light and dark. Arrow left from 1 wraps to 5. Arrow right from 5 wraps to 1. Arrow up matches arrow left, and arrow down matches arrow right.
- Space on a focused unselected mood calls `onChanged` with that mood. Space on the already selected mood does not call `onChanged`. A tap on mood 2 still calls `onChanged` with 2.
- `getSemantics` on the picker has `role` `SemanticsRole.radioGroup`. Option labels are `1 Awful`, `2`, `3`, `4`, and `5 Great`. The selected option has `isChecked` `CheckedState.isTrue` and `isInMutuallyExclusiveGroup` true. The others have `CheckedState.isFalse`. `isSelected` stays `Tristate.none`, and `isButton` is false. The caption and the digit are not separate semantics nodes.
- In `journal_editor_test.dart`, on phone (`desktop: false`, width `kDesktopLayoutMinWidth - 200`) and desktop (`desktop: true`, width `kDesktopLayoutMinWidth + 125`), Tab from Subject focuses mood 1 when the editor mood is null, and mood 4 when the editor is opened with `mood: 4`.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.

**Commit:** the commit-gate commands succeed with no warning or error, except the Firebase notice named in the commit gate.
