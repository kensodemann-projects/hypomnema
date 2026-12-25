# Pull request review

PR: https://github.com/kensodemann-projects/hypomnema/pull/97  
Branch: `89-mood-trend`  
Base: `main`  
Issue: #89 Mood trend

## Summary

Reviewed the resulting diff for the Mood Trend journal tab, domain calculations, shared `TimeChart`, and tests. Root `PLAN.md` was ignored. The domain math, empty states, range switching, and phone/desktop shells are largely in place, and private entries are included in the averages. Request changes: chart points are laid out at half the mock-up size, x-axis ticks miss the mock-up dates and can collapse to a single label, weekly points can fall before the axis, desktop period detail can throw after the range rolls forward, and private content can stay visible after an entry is made private again.

## Finding counts

| Category                                   | Count |
| ------------------------------------------ | ----: |
| 🔒 Security concerns (immediate attention) |     1 |
| ⚡ Performance issues/optimizations        |     0 |
| 🧹 Code cleanup and maintainability        |     7 |
| 📚 Documentation gaps                      |     0 |
| ✅ Positive feedback                       |     4 |
| 🚨 Critical blockers                       |     4 |
| 💭 Questions for discussion                |     1 |
| **Total**                                  |    17 |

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

**Issue:** Mock-up mood points are 16×16. `TimeChart._positionedPoint` always gives the point child an 8×8 box (`kTimeChartDefaultPointRadius * 2`). `_ChartMoodPoint` asks for 16×16, but the tight 8×8 constraints shrink it. The mood number is then drawn in a box smaller than the mock-up, and the tap target is 8×8.

**Suggestion:** Let the caller supply the point size, or size mood points to 16 and expand the hit target:

```dart
const moodPointSize = 16.0;
return Positioned(
  left: offset.dx - moodPointSize / 2,
  top: offset.dy - moodPointSize / 2,
  width: moodPointSize,
  height: moodPointSize,
  child: child,
);
```

Keep the default 8×8 circle for non-mood charts.

**Why:** Issue #89 and the phone requirements need each point large enough to read its number. The current layout cannot match the mock-up swatch.

### [BLK-002]

**Issue:** `moodTrendChartTicks` does not produce the mock-up x labels. For the mock-up clock of 14 Nov 2026, 30-day ticks are `Nov 1`, `Nov 8`, `Nov 15` instead of `Oct 18`, `Oct 25`, `Nov 1`, `Nov 8`, `Nov 14`. The helper steps 7 days from `axisStart + 3` and keeps only day-of-month 1, 8, 15, or 22, then appends `axisEnd` (tomorrow). On 25 Dec 2026 the 30-day axis can show only `Dec 26`. Monthly ticks start on the first of the month, which can fall before `axisStart` (`Aug 1` when the 90-day axis starts `Aug 16`). The 1-year mock-up uses even months (`Dec`, `Feb`, …); the implementation steps two months from the axis-start month and can repeat `Nov` at both ends.

**Suggestion:** Build ticks from the selected range and `rangeEnd` (today), matching the mock-up lists. For 30 days, emit weekly labels and today. For 90 days, emit the range-start label plus month starts that fall inside the axis. For 1 year, emit every other month inside the axis, and include the year when the span crosses January.

**Why:** Issue #89 requires the chart to match the mock-ups. A 30-day axis with one label, or month labels drawn left of the plot, does not meet that.

### [BLK-003]

**Issue:** A weekly point sits on that week’s Sunday, including a partial first week. `axisStart` is `rangeStart - 1 day`. When `rangeStart` is Tuesday through Saturday, that Sunday is before `axisStart`. Example: 1-year range ending 14 Nov 2026 starts Saturday 15 Nov 2025; the first Sunday is 9 Nov 2025, five days before `axisStart` 14 Nov 2025. `_xForDate` does not clamp, so the point plots left of the axis.

**Suggestion:** Extend `axisStart` to the earlier of `rangeStart - 1` and the first weekly point’s Sunday, or start the axis on the Sunday of the first partial week. Keep the point on that Sunday, as the issue requires.

**Why:** A partial edge week must still get a visible point on the calendar-time axis.

### [BLK-004]

**Issue:** Desktop period detail looks up `_periodSelectedId` with `entries.firstWhere(...)`. Period membership is filtered to the current range. At local midnight the 30/90/365-day window moves forward. If the selected entry falls out of range while other entries remain in the selected week, `firstWhere` throws.

**Suggestion:** Reconcile selection the way the journal list does. If the current id is missing, select the first remaining period entry, or return to the chart when the period is empty:

```dart
final match = entries.where((e) => e.id == _periodSelectedId);
if (match.isEmpty) {
  return const SizedBox.shrink();
}
final entry = match.first;
```

Also clear `_selectedPeriod` when that period no longer has in-range entries.

**Why:** Mood Trend stays mounted on the journal. A range roll while a period is open should not crash the tab.

### [QST-001]

**Issue:** Requirements say the 30-day and 1-year phone charts scroll with the mood axis pinned. The phone mock-up also pins that axis on the 90-day chart, which does not scroll.

**Suggestion:** Confirm whether 90-day phone should keep the pinned mood swatches from `docs/ui-mockups/phone/mood-trend.html`, or numeric labels as currently implemented.

**Why:** The written pin rule and the mock-up differ for the non-scrolling range. The implementation followed the scroll rule only.
