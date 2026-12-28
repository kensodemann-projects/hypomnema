# PLAN-98 — Phone Mood summary cards have different heights

Issue: [#98](https://github.com/kensodemann-projects/hypomnema/issues/98) (OPEN).

On the phone Mood page, `_phoneSummaryRow` in `lib/features/journal/ui/mood_trend.dart` lays out Avg mood, Entries, and Days or Weeks as three `_trendCard` children of a `Row`. The row uses the default `CrossAxisAlignment.center`. The Avg mood card is taller because it stacks a 48-pixel `MoodSwatch` (`MoodSwatchSize.large`), a 6-pixel gap, and a `labelMedium` label. The Entries and Days or Weeks cards stack a `titleLarge` number and a `labelMedium` label, so they are shorter and sit at a different vertical position. Desktop summary cards in `_desktopSummaryRow` already share one height. Widget coverage is in `test/features/journal/ui/mood_trend_test.dart`.

**Out of scope**

- Desktop Mood Trend summary cards, chart, notes, and range picker.
- Changing the numbers, labels, or mood swatch on the phone summary cards.
- Changing the equal widths or the 8-pixel gaps between those cards.

**Contract**

- Phone labels stay `Avg mood`, `Entries`, and `Days` on 30 days, or `Weeks` on 90 days and 1 year.
- The Avg mood card still shows a large mood swatch. The other two cards still show their current counts.

## File order

| Order | Step       | Status | Files                                                                      |
| ----- | ---------- | ------ | -------------------------------------------------------------------------- |
| 1     | [STEP-001] |        | `test/features/journal/ui/mood_trend_test.dart`, then `lib/features/journal/ui/mood_trend.dart` |

## Commit gate

```bash
make web
make check
```

Every commit-gate command must succeed with no warning or error before the agent commits that step, except the Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema`.

## [STEP-001] Equalize phone Mood summary card heights

**Status:**

**Acceptance criteria:** On a phone-width Mood page with entries in the selected range, the Avg mood, Entries, and Days or Weeks cards share one height on 30 days, 90 days, and 1 year, in the light theme and the dark theme. Content in each of those cards is vertically centered. The cards keep equal width and the current 8-pixel spacing. Numbers, labels, and the mood swatch stay as they are. Desktop summary cards stay as they are.

**Files**

1. `test/features/journal/ui/mood_trend_test.dart` — assert equal height, equal width, 8-pixel gaps, and vertically centered content for the three phone summary cards on 30 days, 90 days, and 1 year, in light and dark themes. Keep the existing desktop summary assertions.
2. `lib/features/journal/ui/mood_trend.dart` — stretch the three phone summary cards to one height and center each card's content.

**Change**

In `_phoneSummaryRow`, wrap the existing `Row` in `IntrinsicHeight` and set `crossAxisAlignment: CrossAxisAlignment.stretch` so the three `Expanded` cards take the height of the tallest card. Keep the two `SizedBox(width: 8)` gaps. Give each card `Column` `mainAxisAlignment: MainAxisAlignment.center` so the swatch, numbers, and labels sit in the vertical center of the stretched card. Leave `_trendCard` padding at `EdgeInsets.all(12)`. Leave `_desktopSummaryRow` and `_desktopSummaryCard` unchanged.

In the Mood Trend widget tests, find each phone summary card as the `DecoratedBox` ancestor of its label. Pump populated entries at the existing phone size. For 30 days, 90 days, and 1 year, and for `AppTheme.light` and `AppTheme.dark`, assert that the three cards have the same height and the same width, that the horizontal gap between neighboring cards is 8, and that the vertical center of each card's content matches the vertical center of that card. On 90 days and 1 year, the third label is `Weeks`. Assert that `Avg mood`, the large mood swatch, and the two counts still appear.

**Spot-check**

```bash
flutter test test/features/journal/ui/mood_trend_test.dart
```

- The new phone summary-card assertions pass on 30 days, 90 days, and 1 year, in light and dark themes.
- Existing Mood Trend tests still pass, including the desktop summary labels.

**Done when:** the acceptance criteria hold, and the commit-gate commands succeed with no warning or error, except the Firebase CLI notice named above.

**Commit:** the agent commits after the commit-gate commands succeed with no warning or error.
