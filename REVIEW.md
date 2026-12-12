# Review of pull request 84

## Summary

Reviewed the `main` diff for [#84](https://github.com/kensodemann-projects/hypomnema/pull/84) (calendar-period bounds, `judgeCalendarPeriods`, streaks, and the domain tests). Approve. For real `YYYY-MM-DD` dates, day, week, and month bounds, verdict order, and streak rules match issue #74, and the tests lock the plan's examples. Completed: CLN-001. `judgeCalendarPeriods` parses `startDate` and every entry date before the future-start check and the count, and `2026-12-7`, `2027-02-31`, and `2026-12-04T00:30:00` each throw `InvalidCalendarDateException`. CLN-002 is still open: a date after the current period, an interrupted period that contains today, and a week that crosses the new year stay unlocked. One open question is whether a count below 1 should fail in the engine.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     0 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     2 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     2 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |     5 |

## Findings

### 🧹 Code cleanup and maintainability

[CLN-001]

**Status:** complete

**Issue:** `judgeCalendarPeriods` treats the goal as not started when today's `YYYY-MM-DD` string sorts before `startDate`. On 9 December 2026, the unpadded start `2026-12-7` sorts after today, so the call returns an empty `CalendarJudgment` with both streaks at 0 even though `2026-12-07` is in `entryDates`. An impossible start that sorts after today, such as `2027-02-31`, does the same. `calendarPeriodContaining` throws `InvalidCalendarDateException` for `2026-02-31`, which sorts before that day and therefore reaches the parser. `_countEntries` uses the same string compare. In December 2026, both `2026-12-04xyz` and `2026-12-04T00:30:00` fall inside `2026-12-01`..`2026-12-31` and count. That datetime string on the day period `2026-12-04` counts as 0, because it sorts after that day's end.

**Suggestion:** `judgeCalendarPeriods` parses `startDate` and every entry date with `_parseDate` before the future-start check and the count, then passes the canonical strings into the loop.

```dart
final today = _formatDate(now.toLocal());
final goalStart = _formatDate(_parseDate(startDate));
if (today.compareTo(goalStart) < 0) {
  return const CalendarJudgment(
    periods: [],
    currentStreak: 0,
    longestStreak: 0,
  );
}

final dates = [
  for (final date in entryDates) _formatDate(_parseDate(date)),
];
```

`2026-12-7`, `2027-02-31`, and an entry of `2026-12-04T00:30:00` on a December goal each throw `InvalidCalendarDateException`.

**Why:** The future-start check and `_countEntries` compare those canonical `YYYY-MM-DD` strings. An unpadded or impossible start fails the same way `calendarPeriodContaining` fails an impossible day. A stored local datetime fails the call instead of counting toward December or adding nothing on the day period `2026-12-04`.

[CLN-002]

**Issue:** The suite locks the plan's listed cases. Three behaviors the implementation already has stay unlocked: a date after the current period's end, an interrupted period that contains today, and a week that crosses the new year.

**Suggestion:** Add these cases beside the existing judgment tests.

```dart
// start 2026-12-07, day, now DateTime(2026, 12, 8, 12)
// entryDates: ['2026-12-07', '2026-12-15']
// two periods; 2026-12-15 is absent
// 2026-12-08 entryCount 0, inProgress, current true

// start 2026-12-09, day, now DateTime(2026, 12, 10, 10)
// dates on both days, interruptedPeriodStarts: {'2026-12-10'}
// 2026-12-10 verdict interrupted, entryCount 1, current true
// currentStreak 1, longestStreak 1

// calendarPeriodContaining(date: '2026-01-01', period: week)
// startDate 2025-12-28, endDate 2026-01-03
```

**Why:** The loop stops at the period that contains today, so `2026-12-15` adds no period. An interrupted today keeps `current` true and leaves the streak at the previous met days. `2026-01-01` is a Thursday, and the Sunday formula yields 28 December 2025 through 3 January 2026. The week tests stay inside 29 November through 12 December 2026, so they never reach that boundary.

### ✅ Positive feedback

[POS-001]

**Issue:** Verdict order matches issue #74. A period whose entry count has reached the target is `met`, including the current period. Otherwise the current period is `inProgress`. A finished first period whose start date falls after that period's first day is `partial`. Any other finished period is `missed`. `interruptedPeriodStarts` then replaces that verdict and leaves `entryCount` as the number of dates that counted.

**Suggestion:** Keep that order. Streaks walk oldest first: `met` adds one, `missed` sets the running streak back to 0, and `partial`, `inProgress`, and `interrupted` leave it. `currentStreak` is the running value at the end. `longestStreak` is the highest running value. When today is before the start date, the period list is empty and both streaks are 0. A second call with a changed date list is what recalculates a period. The judgment is the return value.

**Why:** A Friday weekly goal that reaches the count by Saturday is met, and the same goal that ends short is partial once the week is over. Today still inside that week stays in progress until the count is met, and then it extends the streak. An interrupted day that itself has an entry stays out of the streak and leaves the met days on either side in place. The domain tests cover those cases, including two dates on the start day counting as two because privacy stays outside the function. The 27 tests in `calendar_period_test.dart` pass.

[POS-002]

**Issue:** Day, week, and month bounds are inclusive local dates. Weeks run Sunday through Saturday with `day - (weekday % 7)`, the same formula as `_sunday` in `journal_list.dart`. Months run from the first through `DateTime(year, month + 1, 0)`, so February 2024 ends on the 29th and February 2025 ends on the 28th. `calendarDateFromDateTime` accepts a wall-clock `YYYY-MM-DDTHH:MM:SS` and returns the leading date only after that value round-trips. `calendarPeriodContaining` rejects impossible days the same way.

**Suggestion:** Keep the shared Sunday formula and the round-trip check. `InvalidCalendarDateException.toString` names the failure, in line with `InvalidJournalingGoalException` and `InvalidJournalEntryException`.

**Why:** The journal list and this engine place the same local date in the same week. `2026-02-31`, `2026-12-04T24:00:00`, a date-only string passed to the datetime helper, and a datetime passed to the period helper all fail. The boundary tests cover 4–6 December 2026 and both Februaries.

### 💭 Questions for discussion

[QST-001]

**Issue:** `JournalingGoal.restore` rejects a count below 1. `judgeCalendarPeriods` accepts 0. Every period then satisfies `entryCount >= count`, so each one is `met`. From 7 December through 8 December 2026 with no entries, both streaks are 2.

**Suggestion:** Decide whether this engine is the gate. If a later caller can pass a raw count, throw before building periods when `count < 1`. If only `JournalingGoal` will call it, leave the check on the goal.

**Why:** A count of 0 currently looks like a perfect streak. A dashboard that skips the goal type's check would show that streak for a goal with no entries.
