# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/97  
Branch: `89-mood-trend`  
Base: `main`  
Issue: #89 Mood trend

## Summary

Re-reviewed the resulting diff for the Mood Trend journal tab, domain calculations, shared `TimeChart`, mock-up series stroke, and tests. Root `PLAN.md` was ignored. BLK-001 through BLK-004 and CLN-001 through CLN-007 are satisfactorily fixed, including the later phone 90-day pinned mood axis. One earlier security finding is still open, and the later pinned-axis hug leaves a weekly mood point able to overlap that axis. Request changes.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     1 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     1 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     4 |
| 🚨 Critical blockers                       |     0 |
| 💭 Questions for discussion                |     0 |
| **Total**                                  |     6 |

## Findings

### [SEC-001]

**Issue:** On desktop, Mood Trend period detail keeps `_contentRevealed` after the selected entry is made private again. `JournalScreen` resets reveal state from the entry watch through `_rememberViewedEntry`. `MoodTrend` updates reveal state only when a list row is opened or the selected id is reconciled, and `_togglePeriodPrivacy` does not refresh `_revealEntryId` / `_revealEntryPrivate`. After Show Content, Make Public, then Make Private, the subject and text can remain visible.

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

**Status:** Complete

**Issue:** Mood Trend layout helpers were named `_phoneBody` / `_desktopBody`, the phone period tree was inlined, and empty-state padding branched on `widget.desktop` inside one method.

**Recheck:** Populated shells are `_phoneLayout` and `_desktopLayout`. Empty states use `_phoneEmptyLayout` and `_desktopEmptyLayout`. Period views use `_phonePeriodLayout` / `_desktopPeriodLayout` and `_phonePeriodListPane` beside the desktop panes.

**Why:** Phone and desktop now sit at the same abstraction level as the journal screen.

### [CLN-002]

**Status:** Complete

**Issue:** Chart points and axes copied mood fill colors and digit styles into `_ChartMoodPoint` and `_MoodAxisSwatch`.

**Recheck:** `MoodSwatch` now has `chartPoint` (16px) and `chartAxis` (18px). Mood Trend uses those sizes for points and axes. The duplicate chart swatch widgets are gone.

**Why:** Mood color, radius, and digit style have one owner.

### [CLN-003]

**Status:** Complete

**Issue:** Several branches did no work: a same-year `includeYear` argument, identical month-label ternaries, unused `now` on `moodTrendChartTicks`, and a 90-day pixels-per-day value that never scrolled.

**Recheck:** `_formatRangeLabel` uses `_monthDay` without a dead `includeYear` flag on the same-year path. Month labels use `_monthAbbrev`. `moodTrendChartTicks` reads `now` for today. Phone scroll pixels are `22` for 30 days and `3` for 1 year, with no unused 90-day case.

**Why:** The remaining tick and label branches do real work.

### [CLN-004]

**Status:** Complete

**Issue:** Tests did not open the Mood / Mood Trend tab from `JournalScreen`, cover the 1-year range, check dark theme, or assert the 16px point size. Tick labels were later covered by the BLK-002 `moodTrendChartTicks` tests.

**Recheck:** Journal screen tests tap `journal-tab-mood` and find `mood-trend-chart` on phone and desktop. Mood trend tests select 1 year, pump the dark theme, and assert chart point size. Tick labels stay in the existing `moodTrendChartTicks` group.

**Why:** The earlier coverage gaps for tab wiring, 1-year UI, dark theme, and point size are closed without repeating the tick-label cases.

### [CLN-005]

**Status:** Complete

**Issue:** The mood-trend domain and widget tests each defined a local `_entry` helper around `JournalEntry.restore`.

**Recheck:** `test/helpers/journal_entry_fixture.dart` holds `journalEntryFixture`, and both mood-trend test files use it for the shared restore shape.

**Why:** The duplicated fixture now lives in one helper.

### [CLN-006]

**Status:** Complete

**Issue:** The mock-up mood series uses `stroke: var(--outline)`. `TimeChartPainter` drew every series with `colorScheme.primary`. Series width stays the shared 2.5px default on both the mock-ups and the chart.

**Recheck:** Mood Trend passes `colorScheme.outline` as `seriesColor`. Default charts still use `primary`. The mock-up `.mood-line` rule keeps `outline` and inherits the 2.5px series width.

**Why:** Issue #89 asks phone and desktop to match `mood-trend.html`. The mood line color is part of that chart.

### [CLN-007]

**Status:** Complete

**Issue:** The phone mock-up keeps the pinned mood-swatch axis for 30 days, 90 days, and 1 year. Implementation pinned that axis only when the chart scrolls. The 90-day phone chart drew numeric y labels instead.

**Recheck:** Phone charts now pass `pinYAxis: true` and `_phoneMoodYAxis` for every range. Scroll stays limited to 30 days and 1 year. The 90-day phone test asserts five chart-axis swatches and a zero horizontal scroll extent.

**Why:** The 90-day phone chart now keeps the color-and-number axis from `mood-trend.html`.

### [CLN-008]

**Issue:** After the phone chart pins a custom mood axis, `TimeChart` sets the plot left margin to `0`. A 16px mood point is centered on its date, so a weekly point that sits on `axisStart` is drawn 8px into the 30px axis column. Weekly ranges can place that first Sunday on `axisStart`, and the phone 90-day chart shows that left edge without scrolling. The phone mock-up keeps a 12px plot inset beside the pinned axis (`noYAxis` in `shared.js`).

**Suggestion:** Keep the unlabeled 12px plot inset when the y-axis is pinned, matching the mock-up:

```dart
plotMarginLeft: widget.pinnedYAxis != null
    ? kTimeChartPlotMarginLeftUnlabeled
    : null,
```

Add a phone 90-day test that a weekly point on `axisStart` stays to the right of the pinned mood swatches.

**Why:** Issue #89 asks the phone layout to match `mood-trend.html`. The first weekly swatch should stay on the plot, clear of the axis numbers.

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

**Recheck:** `TimeChart` now takes `pointSize`, Mood Trend passes `kTimeChartMoodPointSize` (16), and `_positionedPoint` lays the child out in that box. Default charts still use the 8×8 circle. `time_chart_test.dart` asserts the custom layout box. Mood trend, domain, and time chart tests passed.

**Why:** Points can now match the mock-up swatch and show the mood number at the intended size.

### [BLK-002]

**Status:** Complete

**Issue:** `moodTrendChartTicks` missed the mock-up x labels, could collapse the 30-day axis to a single tomorrow label, and could place month ticks before `axisStart`.

**Recheck:** For 14 Nov 2026, 30-day ticks are `Oct 18`, `Oct 25`, `Nov 1`, `Nov 8`, `Nov 14`. Year-end 30-day ticks include today. 90-day ticks stay on or after `rangeStart`. 1-year ticks are `Dec`, `Feb`, `Apr`, `Jun`, `Aug`, `Oct`. Tick tests cover those cases.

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

**Status:** Complete

**Issue:** Requirements say the 30-day and 1-year phone charts scroll with the mood axis pinned. The phone mock-up also pins that axis on the 90-day chart, which does not scroll.

**Recheck:** Phone 90-day now pins `_phoneMoodYAxis` and does not scroll. That matches `docs/ui-mockups/phone/mood-trend.html`.

**Why:** The later pin change answers the earlier question in favor of the mock-up.
