# Problem

A signed-in user can write journal entries with a mood from 1 to 5, but the Journal has no mood trend. Feature 2 left the Mood Trend tab for this work. Issue #76, still open and not on `main`, adds Entries and Journaling Goal and leaves Mood Trend absent. `HIGH_LEVEL_PLAN.md` feature 5 and `docs/REQUIREMENTS.md` §6.2, §6.3, §7.3, and §7.5 describe the missing chart. The mock-ups are `docs/ui-mockups/desktop/mood-trend.html`, `mood-trend-empty.html`, `docs/ui-mockups/phone/mood-trend.html`, and `mood-trend-empty.html`.

# Proposed outcome

As a signed-in user, I would like a Mood Trend tab on the Journal that charts my moods over 30 days, 90 days, and one year, so that I can see how my mood changes over time.

This work starts only after issue #76 is on `main`. It adds the Mood Trend tab to the Journal that #76 leaves with Entries and Journaling Goal. It does not add that tab to the Journal as it is on `main` now.

The tab label is Mood Trend on desktop and Mood on phone, matching the mock-ups. The screen includes the range control, the chart, the mock-up summary cards, and the explanatory notes.

The range control offers 30 days, 90 days, and 1 year. The 30-day view plots one point per local day: the average of that day's moods, rounded to the nearest whole number. The 90-day and one-year views plot one point per week. A week is Sunday through Saturday. Each weekly point is that week's average mood, rounded the same way, and sits on that week's Sunday. A partial week at either edge of a 90-day or one-year range still gets a point when that week has entries. Private entries are included. A day or week with no entries has no point. The horizontal axis is calendar time, so days and weeks without points still take up space. Each point uses that mood's color and shows the number, the same look as `MoodSwatch`. Color is never the only indicator. The chart marks Today, as the mock-ups do.

On the 30-day view, consecutive points are connected by a line. The line breaks wherever 7 or more consecutive days have no entries. On a weekly view, consecutive weekly points stay connected even when 7 or more days between the underlying entries have none. The weekly line breaks when one or more whole weeks have no point.

The summary cards show average mood for the selected range, rounded and shown as a mood swatch; the entry count, including private entries; and the number of days with an entry on the 30-day view, or weeks with an entry on the 90-day and one-year views. The notes say that a point is that day's or week's average mood, rounded; that no point means no entries, not an unknown mood; that the line breaks after 7 or more days without entries; and, on phone, that private entries are included.

A chart point is selectable. Selecting a point shows that day's or week's entries the same way the journal does, on phone and desktop. Private entries still hide subject and text until Show Content.

When the journal has no entries, the tab shows the empty "No moods yet" state from the empty mock-ups, with Write your first entry. When the journal has entries but none fall in the selected range, the tab shows that same empty state and keeps the range picker visible so the user can switch ranges. The empty copy stays the mock-up text: "Your trend appears here after your first entry."

On phone, the 30-day and one-year charts scroll sideways with the mood axis pinned, and they open at the most recent end. The 90-day phone view fits without scrolling. Phone and desktop each have their own layout, in light and dark themes. Widgets come from `package:material_ui/material_ui.dart`.

This work also builds the shared time chart that target value goals reuse: a calendar-time axis, with room for target lines and line breaks.

Acceptance criteria:

- This work starts only after issue #76 is on `main`, and it adds the Mood Trend tab to that Journal. The tab is Mood Trend on desktop and Mood on phone.
- The user can switch among 30 days, 90 days, and 1 year.
- The 30-day view plots one rounded daily average per local day. The 90-day and one-year views plot one rounded weekly average per Sunday-through-Saturday week, placed on that week's Sunday. A partial week at either edge of a 90-day or one-year range still gets a point when that week has entries.
- Private entries are included. A day or week with no entries has no point. Empty days and weeks still take space on the calendar-time axis.
- Each point uses the mood color and shows the number. The chart marks Today.
- On the 30-day view, the line breaks wherever 7 or more consecutive days have no entries. On a weekly view, weekly points stay connected even when 7 or more days between those entries have none, and the line breaks when one or more whole weeks have no point.
- The summary cards show average mood, entries including private, and days or weeks with an entry. The explanatory notes from the mock-ups are present.
- Selecting a point shows that day's or week's entries the same way the journal does, on phone and desktop. Private entries still hide subject and text until Show Content.
- When there are no entries in the selected range, the tab shows "No moods yet" and Write your first entry, with the mock-up copy "Your trend appears here after your first entry." If the journal has entries outside that range, the range picker stays visible.
- Phone 30-day and one-year charts scroll sideways with the mood axis pinned and open at the most recent end. The phone 90-day chart fits without scrolling.
- Phone and desktop match `mood-trend.html` and `mood-trend-empty.html` in light and dark themes.
- The shared time chart is in place for later target value goals.

# Affected users and systems

Signed-in users of Hypomnema.

- Journal UI in `lib/features/journal/ui/journal_screen.dart`, after issue #76 adds Entries and Journaling Goal.
- Journal entries in `users/{uid}/journalEntries`, read through `JournalEntryRepository.watch()`. Each entry already stores `mood`, `private`, and `localDateTime`. Mood trend uses the local date. No new Firestore collection is required. Existing rules already let a user read only their own data under `users/{userId}`.
- Mood colors and the numbered swatch in `lib/features/journal/ui/mood_swatch.dart`.
- The shared empty-state layout in `lib/shared/ui/empty_state.dart`.
- Local calendar dates already used by the journal list and by the Sunday-through-Saturday week grouping in `lib/features/journal/domain/journal_list.dart` and `lib/features/goals/domain/calendar_period.dart`.
- A new shared time chart, reused later by target value goals.
- Phone and desktop layouts, using `kDesktopLayoutMinWidth` in `lib/core/constants/layout.dart`.
- Mock-ups: `docs/ui-mockups/desktop/mood-trend.html`, `mood-trend-empty.html`, `docs/ui-mockups/phone/mood-trend.html`, and `mood-trend-empty.html`.

Issue #76 is the Journal tab work this depends on. Feature 4 in `HIGH_LEVEL_PLAN.md` is still in progress. No open issue already covers mood trend.

# Constraints

- Wait until issue #76 is on `main`. Do not add the Mood Trend tab to the Journal as it is on `main` now.
- Do not implement this feature as part of capturing intent. `INTENT.md` stays uncommitted. This step does not create a GitHub issue.
- Phone and desktop layouts are both required. A phone screen stretched to desktop width is not enough.
- Light and dark themes. Mood colors stay the same in both.
- UI widgets come from `package:material_ui/material_ui.dart`.
- Ranges use the device's local calendar date. Journal entries are not backdated.
- Period results and chart points are calculated from raw journal entries, not stored.
- No new Firestore collection. No offline-specific work.
- Out of scope: target value goal charts themselves, other goal types, search, and changing journal entry rules.

# Open questions

None remain.
