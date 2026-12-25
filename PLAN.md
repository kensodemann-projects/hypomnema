# PLAN-89 — Mood trend

Issue: [#89](https://github.com/kensodemann-projects/hypomnema/issues/89) (OPEN). Depends on [#76](https://github.com/kensodemann-projects/hypomnema/issues/76), which is closed and already on `main`.

`JournalScreen` in `lib/features/journal/ui/journal_screen.dart` currently shows Entries and Journaling Goal. `_phoneTabs` and `_desktopTabs` have no Mood Trend tab, and `_journalBody` switches only on `_goalTabSelected`. `test/features/journal/ui/journal_screen_test.dart` asserts that `Mood` and `Mood Trend` are absent. Journal entries already stream from `JournalEntryRepository.watch()`, moods render through `MoodSwatch`, empty screens reuse `EmptyState`, and Sunday-through-Saturday weeks already exist in `calendarPeriodContaining` and `groupJournalEntries`. There is no time chart and no mood-trend calculation.

**Decisions**

- Each range is the last N local calendar days, including today: 30, 90, or 365. The default range is 30 days. Chart axis padding follows the mock-ups: one day before the range start and one day after today.
- A 90-day or one-year weekly average, chart point, summary week count, and selected-week list use only entries whose local date falls inside the selected range. A partial week at either edge still gets a point when that week has at least one in-range entry. A partial week whose entries all fall outside the range has no point.
- The range average is the mean of in-range entry moods, rounded to the nearest whole number, then shown as a mood swatch. Days with an entry counts distinct in-range local dates. Weeks with an entry counts weekly points.
- Selecting a chart point replaces the trend body with that day's or week's in-range entries until the user goes Back. Phone shows a journal-style list; opening a row uses the existing phone entry screen. Desktop shows the list beside the selected entry, the same way the Entries tab does. Private entries still hide subject and text until Show Content. No point is selected until the user taps one.
- The shared time chart lives in `lib/shared/ui/time_chart.dart`. It draws a calendar-time axis, connecting lines with breaks, a Today marker, and optional target-value and target-date lines for later reuse. Mood Trend does not draw target lines. The chart is drawn in the app; this work adds no chart package.
- Mood-trend math lives in `lib/features/journal/domain/mood_trend.dart`. Mood Trend UI lives in `lib/features/journal/ui/mood_trend.dart`. `JournalScreen` keeps the header, tabs, entry watch, editor, and phone entry route.
- Chart points use `MoodSwatch` colors and the mood number. They may be smaller than the 28px list swatch so the mock-up point size fits. Color is never the only indicator.
- Phone Mood Trend matches the mock-up and has no Write FAB. Desktop keeps Write in the journal header. The phone selected-entries list includes the same Write FAB as the Entries tab.
- On weekly views, keep the mock-up note that the line breaks after 7 or more days without entries. Weekly lines still break only when one or more whole weeks have no point.

**Out of scope**

- Target value goal charts themselves, other goal types, search, and changing journal entry rules.
- A new Firestore collection or stored chart points.

**Contract**

- Desktop tab: `Mood Trend`. Phone tab: `Mood`. Tab order: Entries, Mood Trend, Journaling Goal.
- Range labels: `30 days`, `90 days`, `1 year`.
- Empty title: `No moods yet`. Empty message: `Each journal entry records a mood from 1 to 5. Your trend appears here after your first entry.` Empty action: `Write your first entry`.
- Desktop summary labels: `Average mood`; `Last 30 days, rounded` / `Last 90 days, rounded` / `Last year, rounded`; `Entries, including private`; `Days with an entry` / `Weeks with an entry`.
- Phone summary labels: `Avg mood`; `Entries`; `Days` / `Weeks`.
- Desktop chart titles: `Daily mood · …` and `Weekly mood · …`. Phone chart titles: `Daily mood` and `Weekly mood`. Phone 30-day and 1-year subtitles include `swipe for earlier days` or `swipe for earlier weeks`.
- Desktop notes: `One point per day: that day's average mood, rounded` or `One point per week: that week's average mood, rounded`; `No point means no entries, not an unknown mood`; `The line breaks after 7 or more days without entries`.
- Phone notes: `One point per day: that day's average mood, rounded.` or `One point per week: that week's average mood, rounded.`; `No point means no entries. The line breaks after 7 or more days without entries.`; `Private entries are included.`
- Today marker label: `Today`.

**File order**

| Order | Step       | Status | Files                                                                                                                                                          |
| ----- | ---------- | ------ | -------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1     | [STEP-001] | complete | `lib/features/journal/domain/mood_trend.dart`, then `test/features/journal/domain/mood_trend_test.dart`                                                         |
| 2     | [STEP-002] | complete | `lib/shared/ui/time_chart.dart`, then `test/shared/ui/time_chart_test.dart`                                                                                     |
| 3     | [STEP-003] | complete | `lib/features/journal/ui/mood_trend.dart`, then `lib/features/journal/ui/journal_screen.dart`, then `test/features/journal/ui/mood_trend_test.dart`, then `test/features/journal/ui/journal_screen_test.dart` |
| 4     | [STEP-004] | complete | `lib/features/journal/ui/mood_trend.dart`, then `lib/features/journal/ui/journal_screen.dart`, then `test/features/journal/ui/mood_trend_test.dart`             |

**Commit gate**

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before the agent commits that step. The Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema` does not fail the gate.

## [STEP-001] Calculate mood trend points and summaries

**Status:** complete

**Acceptance criteria:** From raw journal entries and a local clock, the 30-day view yields one rounded daily average per local day, the 90-day and 1-year views yield one rounded weekly average per Sunday-through-Saturday week placed on that week's Sunday, private entries count, empty days and weeks have no point, partial edge weeks use only in-range entries, summaries match the selected range, 30-day lines break after 7 or more empty days, and weekly lines break when one or more whole weeks have no point.

**Files**

1. `lib/features/journal/domain/mood_trend.dart` — range windows, daily and weekly points, line segments, summaries, and the in-range entries for a selected day or week
2. `test/features/journal/domain/mood_trend_test.dart` — asserts those calculations from fixed local dates and moods

**Change**

Add mood-trend domain types and a function that takes journal entries, `now`, and a range of 30 days, 90 days, or 1 year.

- Inclusive local range: today and the previous 29, 89, or 364 days. Use each entry's stored `localDateTime` date. Do not convert through UTC.
- 30-day points: group in-range entries by local date, average the moods, round to the nearest whole number. A date with no entries has no point.
- Weekly points: a week is Sunday through Saturday. Average only that week's in-range entries, round the same way, and place the point on that week's Sunday. Include a partial edge week when it has at least one in-range entry.
- Summaries: rounded mean of in-range entry moods, in-range entry count including private entries, and either distinct in-range days with an entry or weeks with a point.
- Line segments: on 30 days, connect consecutive points when fewer than 7 consecutive days with no entries lie between them. On weekly views, connect consecutive weekly points even when 7 or more days between the underlying entries have none, and break when one or more whole weeks have no point.
- Selected period: return the in-range entries for a chosen day, or for a chosen week's Sunday, newest first.

**Spot-check**

```bash
flutter test test/features/journal/domain/mood_trend_test.dart
```

- Daily and weekly averages round half away from zero to a whole mood from 1 through 5.
- Private entries change the average and the entry count.
- A 30-day gap of 6 empty days stays connected; a gap of 7 empty days breaks.
- Adjacent weekly points stay connected across empty days inside those weeks; a missing week breaks the line.
- A partial edge week ignores entries outside the range.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-002] Build the shared time chart

**Status:** complete

**Acceptance criteria:** A shared time chart plots points on a calendar-time axis, leaves space for empty days and weeks, connects or breaks lines as the caller specifies, marks Today, can draw optional target-value and target-date lines, and can pin a vertical axis while the plot scrolls sideways.

**Files**

1. `lib/shared/ui/time_chart.dart` — calendar-time chart with points, line breaks, Today, optional targets, and optional pinned axis plus horizontal scroll
2. `test/shared/ui/time_chart_test.dart` — asserts axis labels, Today, line breaks, optional targets, and that a wide plot can scroll

**Change**

Add `TimeChart` in `lib/shared/ui/`. Callers pass the axis start and end, points with a date and a numeric value, which consecutive points connect, x-axis ticks, y-axis ticks, an optional Today date, and optional target value and target date. Empty dates still occupy horizontal space. Mood Trend will later pass mood values; this step may draw a default point and must allow a caller-supplied point child so a later step can draw mood color and number.

Support a layout that pins the vertical axis and scrolls the plot sideways, opening at the most recent end. Target value goals will reuse this widget later; do not add goal screens in this step.

**Spot-check**

```bash
flutter test test/shared/ui/time_chart_test.dart
```

- Today is labeled when a Today date is supplied.
- A gap marked as a break does not draw a connecting line.
- Optional target lines appear only when the caller supplies them.
- A plot wider than the viewport can scroll, and the initial offset shows the most recent end.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-003] Add the Mood Trend tab with chart, summaries, notes, and empty states

**Status:** complete

**Acceptance criteria:** The Journal shows Mood Trend on desktop and Mood on phone. The user can switch among 30 days, 90 days, and 1 year. The populated tab matches the mock-up cards, chart, Today marker, notes, and phone scrolling. Empty journals hide the range picker. A journal with entries outside the selected range keeps the range picker and shows the same empty copy.

**Files**

1. `lib/features/journal/ui/mood_trend.dart` — phone and desktop Mood Trend layouts, range control, chart, summary cards, notes, and empty state
2. `lib/features/journal/ui/journal_screen.dart` — add the Mood Trend tab between Entries and Journaling Goal, and show the Mood Trend body for that tab
3. `test/features/journal/ui/mood_trend_test.dart` — asserts ranges, points, summaries, notes, empty states, phone scroll, and phone versus desktop labels
4. `test/features/journal/ui/journal_screen_test.dart` — update tab expectations that currently require Mood Trend to be absent

**Change**

Replace the boolean goal-tab flag with a three-way Journal tab. Insert Mood Trend after Entries. Phone label `Mood`, desktop label `Mood Trend`, icon `Icons.show_chart`. Keep `_phoneLayout` / `_desktopLayout` and add symmetric Mood Trend pane helpers.

`MoodTrend` reads the watched entries and `clock`. While entries are loading, show the same progress indicator pattern as the journal. When the watch failed, keep the current empty shrink behavior.

When the journal has no entries, show `EmptyState` with the contract copy and `Write your first entry`, and hide the range picker. When the journal has entries but none in the selected range, show that same empty state and keep the range picker.

When the selected range has points, show the mock-up summary cards, `TimeChart` with mood-colored numbered points, the Today marker, and the notes. Default range is 30 days. Phone 30-day and 1-year charts scroll sideways with the mood axis pinned and open at the most recent end. Phone 90-day fits without scrolling. Use `kDesktopLayoutMinWidth` through `desktopLayoutFor`. Match light and dark themes. Do not add point selection in this step.

**Spot-check**

```bash
flutter test test/features/journal/ui/mood_trend_test.dart test/features/journal/ui/journal_screen_test.dart
```

- Phone shows `Mood`; desktop shows `Mood Trend`.
- Switching ranges changes daily versus weekly points and the summary labels.
- An empty journal hides `30 days`. Entries outside the range keep the range control and still show `No moods yet`.
- Existing journal and goal tab tests still pass with the new third tab.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.

## [STEP-004] Show a selected day's or week's entries from the chart

**Status:** complete

**Acceptance criteria:** Selecting a chart point replaces the trend with that day's or week's in-range entries, shown the same way the journal shows entries on phone and desktop. Private entries hide subject and text until Show Content. Back returns to the same range on the trend.

**Files**

1. `lib/features/journal/ui/mood_trend.dart` — selectable points, Back, and the phone list or desktop list-and-detail for the selected period
2. `lib/features/journal/ui/journal_screen.dart` — open the existing phone entry screen and editor from the selected-period list, and keep privacy reveal behavior
3. `test/features/journal/ui/mood_trend_test.dart` — asserts selection, Back, private cover, phone open, and desktop list-and-detail

**Change**

Make each chart point selectable. On select, replace the trend body with the in-range entries for that day, or for that week's Sunday. Phone lists those entries with `JournalEntryList`; tapping a row opens the existing phone entry screen. Desktop uses the Entries tab list-and-detail pattern, including private cover and Show Content. Provide Back to restore the trend at the same range. Keep the journal header and tabs visible. Phone selected-entries list includes the Write FAB. Do not change journal entry rules.

**Spot-check**

```bash
flutter test test/features/journal/ui/mood_trend_test.dart
```

- Tapping a 30-day point lists that day's entries; tapping a weekly point lists that week's in-range entries.
- A private row shows `Private entry`; detail stays covered until Show Content.
- Back restores the chart, summaries, and selected range.
- Phone opens the existing entry screen; desktop shows list beside detail.

**Done when:** acceptance criteria hold, and the commit-gate commands succeed with no warning or error.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
