# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/97  
Branch: `89-mood-trend`  
Base: `main`  
Issue: #89 Mood trend

## Summary

Reviewed the resulting diff for the Mood Trend journal tab, domain calculations, shared `TimeChart`, and tests. Root `PLAN.md` was ignored. The domain math, empty states, range switching, and phone/desktop shells are largely in place, and private entries are included in the averages. Rechecked BLK-001 through BLK-004 after the follow-up fixes: all four are satisfactorily fixed. Remaining open items are the earlier security, cleanup, and question findings.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     1 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     7 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     4 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |    13 |

## Findings

### [SEC-001]

**Issue:** On desktop, Mood Trend period detail keeps `_contentRevealed` after the selected entry is made private again. `JournalScreen` resets reveal state from the entry watch through `_rememberViewedEntry`. `MoodTrend` updates reveal state only when a list row is opened, and `_togglePeriodPrivacy` does not refresh `_revealEntryId` / `_revealEntryPrivate`. After Show Content, Make Public, then Make Private, the subject and text can remain visible.

**Suggestion:** Reconcile reveal state whenever `entries` changes, matching the journal detail pane:

```dart
@override
void didUpdateWidget(MoodTrend oldWidget) {
  super.didUpdateWidget(oldWidget);
  final entries = widget.entries;
  if (entries == null || _periodSelectedId == null) {
    return;
  }
  JournalEntry? selected;
  for (final entry in entries) {
    if (entry.id == _periodSelectedId) {
      selected = entry;
      break;
    }
  }
  _rememberViewedEntry(selected ?? /* keep previous ids */);
}
```

Also call `_rememberViewedEntry` for the auto-selected first period entry in `_selectChartPeriod`. After a successful privacy toggle, the rebuilt entry should hide private content until Show Content.

**Why:** Requirements keep private subject and text off screen until Show Content for that viewing. Making an entry private again must cover it.

### [CLN-001]

**Issue:** Mood Trend layout helpers are named `_phoneBody` / `_desktopBody`, and `_periodBody` inlines the phone tree while desktop extracts `_desktopPeriodListPane` and `_desktopPeriodDetailPane`. Empty-state padding also branches on `widget.desktop` inside one method. Workspace layout rules ask for `_phoneLayout` / `_desktopLayout`, symmetric pane helpers, and one extracted branch per form factor.

**Suggestion:** Rename the populated shells to `_phoneLayout` and `_desktopLayout`. Extract `_phonePeriodLayout` / `_desktopPeriodLayout` and `_phonePeriodListPane` beside the existing desktop panes. Keep `build` as dispatch only.

**Why:** The journal screen already uses that split. Matching it keeps phone and desktop at the same abstraction level.

### [CLN-002]

**Issue:** Chart points and axes copy mood fill colors and digit `TextStyle`s into `_ChartMoodPoint` and `_MoodAxisSwatch`. Issue #89 says mood colors come from `MoodSwatch`, points use the same look as `MoodSwatch`, and workspace text-role rules leave mood digit styles in `MoodSwatch`. `_ChartMoodPoint` also uses the same surface border in light and dark branches.

**Suggestion:** Add compact chart sizes on `MoodSwatch` (16px point, 18px axis) and use that widget for points and axes. Keep the number on the swatch so color is never the only indicator.

**Why:** One owner for mood color, radius, and digit style prevents the chart from drifting from the rest of the journal.

### [CLN-003]

**Issue:** Several branches do no work. `_formatRangeLabel` passes `includeYear: start.year != end.year` on the same-year path, which is always false. Year and 90-day tick labels use `cursor.month == 1 ? _months[cursor.month - 1] : _months[cursor.month - 1]`. `moodTrendChartTicks` takes `now` and never reads it. `_phonePixelsPerDay` returns `12` for 90 days, which never scrolls.

**Suggestion:** Drop the dead `includeYear` argument, use `_months[cursor.month - 1]` directly, remove unused `now`, and omit the unused 90-day pixels-per-day case.

**Why:** Dead branches hide the real tick and label rules and make later mock-up fixes harder.

### [CLN-004]

**Issue:** Tests cover domain averages, line breaks, empty states, phone scroll-to-end, and tapping a point. They do not open the Mood / Mood Trend tab from `JournalScreen`, assert x-axis tick labels, cover the 1-year range, check dark theme, or assert the 16px point size. `journal_screen_test.dart` only checks that the tab labels exist.

**Suggestion:** Add a journal-screen test that taps `journal-tab-mood` and finds `mood-trend-chart`. Add tick-label cases for 30 days, 90 days, and 1 year using a fixed clock. Pump one dark-theme mood trend. Assert the rendered mood point size.

**Why:** The mock-up and issue acceptance criteria are mostly visual. The current tests would still pass with the tick and point-size defects below.

### [CLN-005]

**Issue:** `test/features/journal/domain/mood_trend_test.dart` and `test/features/journal/ui/mood_trend_test.dart` each define a local `_entry` helper around `JournalEntry.restore`. Workspace test layout asks for one shared fixture in `test/helpers/` when the same data appears in more than one file.

**Suggestion:** Put a shared journal-entry fixture in `test/helpers/` and reuse it from the new mood-trend tests.

**Why:** The two files already share the same restore shape, moods, and local timestamps.

### [CLN-006]

**Issue:** The mock-up mood series uses `stroke: var(--outline)` at width 2. `TimeChartPainter` draws every series with `colorScheme.primary` at width 2.5.

**Suggestion:** When `moodAxis` is true, paint the connecting line with `colorScheme.outline` and the mock-up stroke width. Keep the primary series color for later target-value charts.

**Why:** Issue #89 asks phone and desktop to match `mood-trend.html`. The line color is part of that chart.

### [CLN-007]

**Issue:** The phone mock-up keeps the pinned mood-swatch axis for 30 days, 90 days, and 1 year. Implementation pins that axis only when the chart scrolls. The 90-day phone chart draws numeric y labels instead.

**Suggestion:** Pin `_phoneMoodYAxis` for every phone range. Keep horizontal scroll only for 30 days and 1 year.

**Why:** The 90-day phone mock-up still shows the color-and-number axis, and issue #89 asks the phone layout to match `mood-trend.html`.

### [POS-001]

**Issue:** Domain calculations match the issue rules for local calendar days, rounded daily and weekly averages, Sunday–Saturday weeks, private entries in the totals, daily line breaks after 7 empty days, and weekly breaks on a missing week.

**Suggestion:** Keep `computeMoodTrend`, `moodTrendEntriesForDay`, and `moodTrendEntriesForWeek` in `lib/features/journal/domain/mood_trend.dart`, with the existing unit tests as the contract.

**Why:** Chart points stay derived from journal entries, and the rounding and gap tests lock the acceptance criteria.

### [POS-002]

**Issue:** `TimeChart` is a reusable calendar-time plot with Today, optional target value and date lines, line breaks, and a pinned y-axis that opens at the recent end.

**Suggestion:** Keep this widget in `lib/shared/ui/time_chart.dart` for later target-value goal charts.

**Why:** Issue #89 asks for that shared chart, and the widget tests cover Today, targets, breaks, and scroll position.

### [POS-003]

**Issue:** Empty journals hide the range picker. A journal with entries outside the selected range keeps the picker and shows the mock-up “No moods yet” copy. Phone and desktop tab labels match the mock-ups.

**Suggestion:** Keep that empty-state split and the Mood / Mood Trend labels.

**Why:** Those behaviors are explicit acceptance criteria and are covered by widget tests.

### [POS-004]

**Issue:** Selecting a chart point opens that day’s or week’s entries with the journal list, desktop detail, phone FAB, and private cover until Show Content. Back restores the chart and range.

**Suggestion:** Keep reusing `JournalEntryList` and `JournalEntryDetail` for the selected period.

**Why:** The selected-period flow stays consistent with the Entries tab, including private-entry covering.

### [BLK-001]

**Status:** Complete

**Issue:** Mock-up mood points are 16×16. `TimeChart._positionedPoint` always gave the point child an 8×8 box (`kTimeChartDefaultPointRadius * 2`). `_ChartMoodPoint` asked for 16×16, but the tight 8×8 constraints shrank it.

**Recheck:** `TimeChart` now takes `pointSize`, Mood Trend passes `kTimeChartMoodPointSize` (16), and `_positionedPoint` lays the child out in that box. `_ChartMoodPoint` is 16×16. Default charts still use the 8×8 circle. `time_chart_test.dart` asserts the custom layout box. Mood trend, domain, and time chart tests passed.

**Why:** Points can now match the mock-up swatch and show the mood number at the intended size.

### [BLK-002]

**Status:** Complete

**Issue:** `moodTrendChartTicks` missed the mock-up x labels, could collapse the 30-day axis to a single tomorrow label, and could place month ticks before `axisStart`.

**Recheck:** For 14 Nov 2026, 30-day ticks are `Oct 18`, `Oct 25`, `Nov 1`, `Nov 8`, `Nov 14`. Year-end 30-day ticks include today. 90-day ticks stay on or after `rangeStart`. 1-year ticks are `Dec`, `Feb`, `Apr`, `Jun`, `Aug`, `Oct`. A scan of 400 clocks found no empty tick lists and no ticks outside the axis. Tick tests cover those cases.

Desktop 90-day now labels `rangeStart` (`Aug 17` on that clock). The mock-up’s first 90-day tick is `Aug 16`, and the mock-up title also says `Aug 16 – Nov 14`. The implemented 90-day window is 90 inclusive local days, so `rangeStart` is `Aug 17`. That one-day mock-up difference is outside this blocker’s collapsed and off-axis tick defect.

**Why:** The axis labels now follow the range and stay on the plot.

### [BLK-003]

**Status:** Complete

**Issue:** A weekly point sits on that week’s Sunday, including a partial first week. `axisStart` was `rangeStart - 1 day`, so a Sunday before that date plotted left of the axis.

**Recheck:** `_chartAxisStart` uses the earlier of `rangeStart - 1` and the first week’s Sunday on weekly ranges. For the 1-year clock ending 14 Nov 2026, `rangeStart` is Saturday 15 Nov 2025 and `axisStart` is Sunday 9 Nov 2025, so a partial-week point on that Sunday is on the axis. Domain tests cover that bound.

**Why:** Partial edge weeks keep a visible point on the calendar-time axis.

### [BLK-004]

**Status:** Complete

**Issue:** Desktop period detail looked up `_periodSelectedId` with `entries.firstWhere(...)`. After the range moved forward, a missing selected id could throw.

**Recheck:** Selection is reconciled to the current period list. Detail uses `_entryById` and returns an empty pane when the id is absent. An empty period schedules a return to the chart. Widget tests cover a removed selected entry and a period with no remaining entries. Those tests passed, and `firstWhere` is gone from this lookup.

**Why:** A range roll or list update while a period is open no longer crashes the tab.

### [QST-001]

**Issue:** Requirements say the 30-day and 1-year phone charts scroll with the mood axis pinned. The phone mock-up also pins that axis on the 90-day chart, which does not scroll.

**Suggestion:** Confirm whether 90-day phone should keep the pinned mood swatches from `docs/ui-mockups/phone/mood-trend.html`, or numeric labels as currently implemented.

**Why:** The written pin rule and the mock-up differ for the non-scrolling range. The implementation followed the scroll rule only.
