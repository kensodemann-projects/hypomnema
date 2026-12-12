# Review: Show the journaling goal on the dashboard

PR: https://github.com/kensodemann-projects/hypomnema/pull/86

## Summary

Reviewed the resulting diff for the signed-in dashboard: the header and journaling-panel summary, the phone and desktop panel, success colors, the shared journal editor presentation, and the shell wiring. Request changes. The desktop card width is measured on the full body, outside the 28px horizontal padding, so the grid becomes two columns earlier than the mock and the card is the wrong width in a range the current tests skip. The Write button also sits inside the panel's tap target. The summary rules, editor sharing, and navigation coverage are in good shape.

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

**Issue:** `_body` measures the desktop column on `constraints.maxWidth`, then applies `EdgeInsets.fromLTRB(28, 24, 28, 40)` inside that measurement. The mock grid lives in the padded page body (`padding: 24px 28px 40px` around `.panel-grid`). The column count therefore flips to two while the padded area still has room for only one column.

At a content width of 640 (`kDesktopLayoutMinWidth + 40`), the current formula yields two columns and a 312px card. The padded width is 584, which fits one 300px column, so the mock card is the full inner width. The switch happens for content widths 616 through 671. `dashboard_screen_test.dart` uses `kDesktopLayoutMinWidth + 150` (750), which is already two columns either way, and the shell desktop tests use `kDesktopLayoutMinWidth + 1`, where the rail leaves a one-column content area. Both miss this band.

**Suggestion:** Measure the width that remains after horizontal padding, and cover that band with a viewport derived from `kDesktopLayoutMinWidth`.

```dart
const _desktopBodyPadding = EdgeInsets.fromLTRB(28, 24, 28, 40);

// inside the desktop LayoutBuilder:
final innerWidth = math.max(
  0.0,
  constraints.maxWidth - _desktopBodyPadding.horizontal,
);
final width = _desktopPanelWidth(innerWidth);
return SingleChildScrollView(
  padding: _desktopBodyPadding,
  child: Align(
    alignment: Alignment.topLeft,
    child: SizedBox(
      width: width,
      child: _journalingPanel(context, summary: summary, desktop: true),
    ),
  ),
);
```

Assert the panel width at `Size(kDesktopLayoutMinWidth + 40, 800)`: one column, width `640 - 56`.

**Why:** A desktop window just above the two-column threshold shows a narrow left card and a large empty region. The mock shows one card across the padded body. A test in that band keeps the padding and the column math on the same width.

[CLN-002]

**Issue:** `FilledButton.icon` for Write is a child of the panel `InkWell` (`lib/app/dashboard_screen.dart`, the `InkWell` in `_journalingPanel` and the button at the bottom of that column). The card and the button are both tap actions. Gesture tests confirm Write does not call `onOpenJournal`, and the button wins the gesture arena. The semantics node for the card still wraps the button, so assistive tech sees a control inside a control.

**Suggestion:** Keep one ink decoration for the card, and make Write a sibling of the summary's `InkWell` so the button is outside that tap action.

```dart
return Material(
  key: const Key('journaling-panel'),
  color: Colors.transparent,
  child: Ink(
    decoration: panelDecoration,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: widget.onOpenJournal,
          child: summaryColumn,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            key: const Key('journaling-write'),
            onPressed: () => _openWrite(context),
            icon: const Icon(Icons.edit),
            label: const Text(_writeLabel),
          ),
        ),
      ],
    ),
  ),
);
```

Keep the existing tests that Write leaves `onOpenJournal` uncalled and that the setting text opens Journal.

**Why:** A screen-reader user can land on the card and activate Journal while focus is meant for Write. Separating the two actions matches the two behaviors the panel already has.

**Documentation:** https://www.w3.org/WAI/ARIA/apg/

### ✅ Positive feedback

[POS-001]

**Issue:** The header and panel rules are a pure function with direct contract tests.

**Suggestion:** Keep `journalingPanelSummary` free of widgets. The tests already lock the November 14 headers, the cross-month and cross-year weeks, once-per-day / four-per-week / twenty-per-month phrasing, an over-target count, entries before `startDate` (including Today on a pre-start entry), a day before `startDate`, and the `createdAt` tie broken by `localDateTime`.

**Why:** The screen can render those strings and flags without re-implementing period judgment, and the rules can change without a widget harness.

[POS-002]

**Issue:** Dashboard and Journal open the editor through one function, and the shell tests cover both panel actions.

**Suggestion:** Keep `openJournalEditor` as the single dialog-or-route path, with `JournalScreen._openEditor` passing the save-versus-update closure and the dashboard passing `repository.save`. The phone and desktop shells use the same text roles, success colors run through `AppColors` equality, `hashCode`, `copyWith`, and `lerp`, and the shell tests check that Write stays on Dashboard while a panel tap selects Journal.

**Why:** The editor presentation cannot drift between the two screens, and the navigation contract is exercised in the shell rather than only on a standalone `DashboardScreen`.

### 💭 Questions for discussion

[QST-001]

**Issue:** The dashboard mock paints the latest mood with `mood-sm` (22×22, radius 6, 13px type) on both phone and desktop. The panel uses `MoodSwatch` at the default `MoodSwatchSize.regular` (28×28, radius 7, 15px type). `MoodSwatch` has regular and large, and the digit styles stay in that widget.

**Suggestion:** Confirm that the 28px swatch is the size to ship. If the mock's 22px swatch is required, add that size inside `MoodSwatch` and use it from the panel on both form factors.

**Why:** The swatch is the one mock size that the shared text-role rules do not already decide. Shipping regular is consistent with the existing widget; shipping 22px matches `dashboard.html` and `dashboard-empty.html`.
