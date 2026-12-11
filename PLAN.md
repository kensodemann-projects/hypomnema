# PLAN-74 — Judge calendar periods from journal entries

Issue: [#74](https://github.com/kensodemann-projects/hypomnema/issues/74) (OPEN). Related to [#72](https://github.com/kensodemann-projects/hypomnema/issues/72).

`JournalingGoal` stores `count`, `JournalingPeriod` (`day`, `week`, or `month`), and `startDate` as `YYYY-MM-DD`. `JournalEntry` stores `localDateTime` as a local wall-clock `YYYY-MM-DDTHH:MM:SS` and `private`. `JournalEntry.revise` changes the subject, mood, text, and private flag, and leaves `localDateTime` and `createdAt` unchanged. `groupJournalEntries` already groups journal weeks from Sunday for the entry list. `isWithinEditWindow` already closes edits 24 hours after `createdAt`. No code counts those entries against the goal. `FirestoreGoalRepository` stores only `count`, `period`, and `startDate`.

**Decisions**

- The calendar period engine is new domain code in `lib/features/goals/domain/calendar_period.dart`. `judgeCalendarPeriods` is a pure function of the count, the period, the start date, the clock, and local entry dates. `JournalingPeriod` keeps its name and stays on `JournalingGoal`.
- The caller passes one `YYYY-MM-DD` date per entry. The same date may appear more than once, and each copy counts. `private` and `createdAt` are not inputs.
- Judged periods run from the period that contains the start date through the period that contains the local calendar day of `now`, oldest first. Every period in that range is returned, including a period whose entry count is 0. Each period carries its inclusive start and end, its entry count, its verdict, and whether it contains that local day.
- `interruptedPeriodStarts` lists start dates of periods the caller has already marked interrupted. A mark replaces met, missed, partial, and in progress for that period. Choosing those dates from a change of count or period is a later task.

**Out of scope**

- The dashboard panel ([#75](https://github.com/kensodemann-projects/hypomnema/issues/75)), Journal progress ([#76](https://github.com/kensodemann-projects/hypomnema/issues/76)), and changing the count or period, including the history and change markers a change leaves ([#77](https://github.com/kensodemann-projects/hypomnema/issues/77)).
- Deriving an interrupted period from a goal change. This plan only honors start dates the caller already marked.
- Persisting period results or streaks, and any edit to `lib/features/goals/data/goal_repository.dart`, `firestore.rules`, or the journal repository.
- The 24-hour edit window, `JournalEntry.revise`, and the week headings in `lib/features/journal/domain/journal_list.dart`.
- Latest mood, display labels, and the Journaling Goal page.

## Contract

- A date on or after `startDate` counts toward the period that contains it. A date before `startDate` stays out of every period's entry count. The calendar day is the whole local date, so `T00:30:00` and `T23:30:00` on that date are the same day. A private entry's date counts the same as a public entry's date.
- A day is that local date. A week is Sunday through Saturday. A month is the first local day of the month through the last. The week that contains Friday 2026-12-04 is 2026-11-29 through 2026-12-05. The month that contains 2024-02-15 is 2024-02-01 through 2024-02-29.
- The first period is the one that contains `startDate`, and it is judged against the full count. When `startDate` is that period's first day, an ended period short of the count is missed. When `startDate` is later in the period, meeting the count is met, and ending short of the count is partial.
- The period that contains the local day of `now` is the current period. Its verdict is `met` once the entry count reaches `count`, and `inProgress` until then. A `met` period adds one to the current streak. A `missed` period resets the current streak to 0. A `partial`, `inProgress`, or `interrupted` period leaves the current streak unchanged. The longest streak is the highest current streak reached. Both streak counts are returned with the periods and are not stored.
- Judging the same goal with a changed date list is the recalculation. The period that contained the changed date gets the new entry count and verdict.

**File order**

| Order | Step       | Status | Files |
| ----- | ---------- | ------ | ----- |
| 1     | [STEP-001] | complete | `lib/features/goals/domain/calendar_period.dart`, then `test/features/goals/domain/calendar_period_test.dart` |
| 2     | [STEP-002] | complete | `lib/features/goals/domain/calendar_period.dart`, then `test/features/goals/domain/calendar_period_test.dart` |
| 3     | [STEP-003] | complete | `lib/features/goals/domain/calendar_period.dart`, then `test/features/goals/domain/calendar_period_test.dart` |

**Commit gate** — the human commits. A spot-check does not replace the gate.

```bash
make web
make check
```

`make check` already runs `flutter test` and the Firestore rules tests. Every commit-gate command must succeed with no warning or error before that commit, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`. The rules tests start their own emulator on port 8180 while the dev suite stays on port 8080. That notice does not fail the gate.

## [STEP-001] Bound day, week, and month in local dates

**Status:** complete

**Acceptance criteria:** A local calendar date resolves to one inclusive period. A day is that date. A week runs Sunday through Saturday. A month runs from the first local day through the last, including 29 February in a leap year. Two wall-clock times on the same local date are the same calendar day.

**Files**

1. `lib/features/goals/domain/calendar_period.dart` — `calendarDateFromDateTime` and `calendarPeriodContaining`.
2. `test/features/goals/domain/calendar_period_test.dart` — day, week, and month bounds.

**Change**

Add `calendarDateFromDateTime`. It returns the leading `YYYY-MM-DD` of a wall-clock datetime. `2026-12-04T00:30:00` and `2026-12-04T23:30:00` both return `2026-12-04`.

Add `CalendarPeriod` with inclusive `startDate` and `endDate`, both `YYYY-MM-DD`. `calendarPeriodContaining` takes that kind of date and a `JournalingPeriod`.

- `day` — start and end are the date itself.
- `week` — Sunday through Saturday, using the same weekday numbering as Dart: Monday is 1 and Sunday is 7. Step back `weekday % 7` days to the Sunday, then take the Saturday six days later. The week of `2026-12-04` is `2026-11-29` through `2026-12-05`. The week of `2026-12-06` is `2026-12-06` through `2026-12-12`.
- `month` — the first through the last local day of that month. `2026-12-09` is `2026-12-01` through `2026-12-31`. `2024-02-15` is `2024-02-01` through `2024-02-29`. `2025-02-15` is `2025-02-01` through `2025-02-28`.

Compare dates as `YYYY-MM-DD` strings. Leave `journal_list.dart` unchanged.

**Spot-check**

```bash
flutter test test/features/goals/domain/calendar_period_test.dart
```

- `2026-12-04T00:30:00` and `2026-12-04T23:30:00` are the calendar date `2026-12-04`, and that day period is `2026-12-04` through `2026-12-04`.
- Friday `2026-12-04`, Sunday `2026-11-29`, and Saturday `2026-12-05` share the week `2026-11-29` through `2026-12-05`. Sunday `2026-12-06` starts the week `2026-12-06` through `2026-12-12`.
- `2026-12-09` is the month `2026-12-01` through `2026-12-31`. `2024-02-15` ends on `2024-02-29`. `2025-02-15` ends on `2025-02-28`.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.

## [STEP-002] Count entries and judge each period

**Status:** complete

**Acceptance criteria:** An entry date on the start date counts, including one saved earlier that same local day. A date before the start date does not count. A private entry's date counts the same as a public one. Two entries on the same date count as two. The first period uses the full count: a late start that ends short of the count is partial, and a start on the period's first day that ends short of the count is missed. The period that contains today is `met` once the count is reached and `inProgress` until then. Judging again with a changed date list recalculates the period that contained the changed date. The judgment is the function's return value.

**Files**

1. `lib/features/goals/domain/calendar_period.dart` — `PeriodVerdict`, `JudgedPeriod`, `CalendarJudgment`, and `judgeCalendarPeriods`.
2. `test/features/goals/domain/calendar_period_test.dart` — counting, partial, missed, in-progress, and recalculation cases.

**Change**

`judgeCalendarPeriods` takes `count`, `period`, `startDate`, `now`, and `entryDates`. `now` contributes its local calendar day only. Build the periods from the one that contains `startDate` through the one that contains that local day, oldest first, with no gaps. When that local day is before `startDate`, return an empty period list.

A date counts in a period when it is on or after `startDate`, the period contains it, and it is on or before that period's end. A date after the current period's end adds no period. `entryCount` is the number of counting dates, so two copies of one date contribute 2.

`PeriodVerdict` is `met`, `missed`, `partial`, or `inProgress`. `JudgedPeriod` has `startDate`, `endDate`, `entryCount`, `verdict`, and `current`. `current` is true only for the period that contains the local day of `now`.

Assign the verdict in this order:

- The entry count is at least `count`: `met`. This includes the current period.
- The period is current: `inProgress`.
- The period is the first period, `startDate` is after its first day, and the period has ended: `partial`.
- Otherwise the ended period is `missed`.

`CalendarJudgment` holds that period list. It does not yet carry streak counts. Call the function again after the date list changes. Do not read `isWithinEditWindow`, and do not store the result.

Cover these cases in the test:

- Start `2026-12-07`, period `day`, count 1, `now` `DateTime(2026, 12, 7, 23, 30)`, and the date from `2026-12-07T00:30:00`. One current period, `entryCount` 1, verdict `met`. A `JournalEntry` whose `createdAt` is `2026-12-06T18:00:00Z` and whose `localDateTime` is `2026-12-07T00:30:00` contributes that same date. The date `2026-12-06` contributes nothing, and the same goal with only that date is current, `entryCount` 0, verdict `inProgress`.
- Two `JournalEntry` values on `2026-12-07`, one `private: true` and one `private: false`, produce two dates. Count 1, `entryCount` 2, verdict `met`.
- Start `2026-12-04`, period `week`, count 1, `now` `DateTime(2026, 12, 5, 12)`. The date `2026-12-03` is inside the week and before the start date, so it does not count. The date `2026-12-04` does. The period is `2026-11-29` through `2026-12-05`, current, `entryCount` 1, verdict `met`.
- The same week and count, with no dates on `2026-12-04` or `2026-12-05`, and `now` `DateTime(2026, 12, 6, 12)`. The first period is `partial` with `entryCount` 0. The current period is `2026-12-06` through `2026-12-12`, `inProgress`, `entryCount` 0.
- The same week, count 1, one date on `2026-12-04`, and `now` `DateTime(2026, 12, 6, 12)`. The first period is `met`. The current period is `inProgress`.
- Start `2026-12-06`, period `day`, count 1, no date on `2026-12-06`, `now` `DateTime(2026, 12, 7, 12)`. `2026-12-06` is `missed`. `2026-12-07` is current and `inProgress`.
- Start `2026-12-09`, period `month`, count 2, dates `2026-12-01` and `2026-12-09`, `now` `DateTime(2026, 12, 9, 12)`. `entryCount` is 1 and the verdict is `inProgress`.
- Four copies of `2026-12-04`, period `week`, count 4, `now` `DateTime(2026, 12, 5, 12)`. `entryCount` 4, verdict `met`.
- Start `2026-12-10`, `now` `DateTime(2026, 12, 9, 12)`. The period list is empty.
- Start `2026-12-07`, period `day`, count 1, `now` `DateTime(2026, 12, 8, 15)`. Dates `2026-12-07` and `2026-12-08` judge both days `met`, and `2026-12-08` is current. The same call with two copies of `2026-12-07` leaves `2026-12-07` `met` with `entryCount` 2, and judges `2026-12-08` `inProgress` with `entryCount` 0.

**Spot-check**

```bash
flutter test test/features/goals/domain/calendar_period_test.dart
```

- The date `2026-12-07` counts on a goal whose start date is `2026-12-07`, and `2026-12-06` does not.
- A private entry and a public entry on `2026-12-07` make `entryCount` 2.
- The week of Friday `2026-12-04` ends unmet as `partial`, and Sunday `2026-12-06` with no entry ends as `missed`.
- Replacing the `2026-12-08` date with a second `2026-12-07` leaves `2026-12-07` met and judges `2026-12-08` in progress with `entryCount` 0.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.

## [STEP-003] Count streaks of met periods

**Status:** complete

**Acceptance criteria:** The current streak and the longest streak count `met` periods. The current period adds to the current streak as soon as its verdict is `met`. An `inProgress`, `partial`, or `interrupted` period leaves the current streak unchanged. A `missed` period resets it to 0. An interrupted period keeps the entry count of its dates and still neither adds to the streak nor resets it. Both numbers are fields on the judgment returned by `judgeCalendarPeriods`.

**Files**

1. `lib/features/goals/domain/calendar_period.dart` — streak fields on `CalendarJudgment`, `interrupted` on `PeriodVerdict`, and `interruptedPeriodStarts` on `judgeCalendarPeriods`.
2. `test/features/goals/domain/calendar_period_test.dart` — current streak, longest streak, and interrupted periods.

**Change**

Add `PeriodVerdict.interrupted`. Add optional `interruptedPeriodStarts`, a set of `YYYY-MM-DD` period start dates, defaulting to empty. After the verdict rules in [STEP-002], a judged period whose `startDate` is in that set gets verdict `interrupted`. Its `entryCount` is still the number of dates that counted. Its `current` flag stays true when it contains the local day of `now`. A date in the set that is not one of those start dates changes nothing.

Add `currentStreak` and `longestStreak` to `CalendarJudgment`. Walk the periods oldest first. A `met` verdict adds one to a running streak and the longest streak becomes that running streak when it is higher. A `missed` verdict sets the running streak back to 0. A `partial`, `inProgress`, or `interrupted` verdict leaves the running streak as it is. `currentStreak` is the running streak at the end. An empty period list has both streaks at 0.

Cover these cases:

- Start `2026-12-07`, period `day`, count 1, dates `2026-12-07`, `2026-12-08`, and `2026-12-09`, `now` `DateTime(2026, 12, 9, 10)`. Three `met` periods, `2026-12-09` current, `currentStreak` 3, `longestStreak` 3.
- The same goal with dates only on `2026-12-07` and `2026-12-08`. `2026-12-09` is `inProgress` and current. `currentStreak` 2, `longestStreak` 2.
- Dates on `2026-12-07`, `2026-12-08`, `2026-12-09`, and `2026-12-11`, `now` `DateTime(2026, 12, 11, 10)`. `2026-12-10` is `missed`. `currentStreak` 1, `longestStreak` 3.
- Start `2026-12-04`, period `week`, count 2, one date on `2026-12-04`, two dates on `2026-12-06`, `now` `DateTime(2026, 12, 6, 12)`. The first period is `partial` with `entryCount` 1. The current period is `met` with `entryCount` 2. `currentStreak` 1, `longestStreak` 1.
- Start `2026-12-07`, period `day`, count 1, dates on `2026-12-07` through `2026-12-10`, `interruptedPeriodStarts` `{2026-12-09}`, `now` `DateTime(2026, 12, 10, 10)`. `2026-12-09` has `entryCount` 1 and verdict `interrupted`. `currentStreak` 3, `longestStreak` 3.
- The same interrupted set with an extra date `2026-12-01` leaves the verdicts and both streaks unchanged.

**Spot-check**

```bash
flutter test test/features/goals/domain/calendar_period_test.dart
```

- Three met days through `2026-12-09` have current streak 3 and longest streak 3.
- Two met days and a current day with no entry have current streak 2.
- Three met days, one missed day, and one met day have current streak 1 and longest streak 3.
- A partial first week and a met current week have current streak 1.
- A met day, an interrupted day that itself has an entry, and the following met days have current streak 3.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase emulator notice named above.

**Commit:** the commit-gate commands succeed with no warning or error.
