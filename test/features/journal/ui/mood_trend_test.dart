import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/domain/mood_trend.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:hypomnema/features/journal/ui/mood_trend.dart';
import 'package:hypomnema/shared/ui/time_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/journal_entry_fixture.dart';
import '../../../helpers/viewport.dart';

final _now = DateTime(2026, 11, 14, 12);
const _phone = Size(kDesktopLayoutMinWidth - 200, 800);
const _desktop = Size(kDesktopLayoutMinWidth + 400, 800);

List<JournalEntry> _trendEntries() => [
  journalEntryFixture(localDateTime: '2026-11-14T08:00:00', mood: 4),
  journalEntryFixture(localDateTime: '2026-11-10T10:00:00', mood: 2),
  journalEntryFixture(localDateTime: '2026-11-03T10:00:00', mood: 5),
];

Future<void> _pumpMoodTrend(
  WidgetTester tester, {
  required Size size,
  required List<JournalEntry>? entries,
  bool watchFailed = false,
  ThemeData? theme,
  DateTime Function()? clock,
  ValueChanged<JournalEntry>? onOpenEntry,
  ValueChanged<JournalEntry>? onEditEntry,
}) async {
  setLogicalViewportSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: MoodTrend(
          entries: entries,
          watchFailed: watchFailed,
          clock: clock ?? () => _now,
          desktop: size.width > kDesktopLayoutMinWidth,
          onWrite: () {},
          onOpenEntry: onOpenEntry ?? (_) {},
          onEditEntry: onEditEntry ?? (_) {},
          onTogglePrivacy: (_) async {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<String> _tickLabels({
  required MoodTrendRange range,
  required DateTime now,
  required bool desktop,
}) {
  final trend = computeMoodTrend(entries: [], now: now, range: range);
  return moodTrendChartTicks(
    range: range,
    rangeStart: trend.bounds.rangeStart,
    axisStart: trend.bounds.axisStart,
    now: now,
    desktop: desktop,
  ).map((tick) => tick.label).toList();
}

Finder _phoneSummaryCard(String label) {
  return find
      .ancestor(of: find.text(label), matching: find.byType(DecoratedBox))
      .first;
}

Rect _phoneSummaryContentRect(WidgetTester tester, Finder card) {
  final content = find.descendant(
    of: card,
    matching: find.byWidgetPredicate(
      (widget) => widget is MoodSwatch || widget is Text,
    ),
  );
  var rect = tester.getRect(content.at(0));
  for (var index = 1; index < content.evaluate().length; index++) {
    rect = rect.expandToInclude(tester.getRect(content.at(index)));
  }
  return rect;
}

String _phoneRangeButton(MoodTrendRange range) => switch (range) {
  MoodTrendRange.days30 => '30 days',
  MoodTrendRange.days90 => '90 days',
  MoodTrendRange.year1 => '1 year',
};

void main() {
  testWidgets(
    'Given populated entries on phone, when the mood trend builds, then summaries, chart, and notes appear',
    (tester) async {
      await _pumpMoodTrend(tester, size: _phone, entries: _trendEntries());

      expect(find.text('Avg mood'), findsOneWidget);
      expect(find.text('Entries'), findsOneWidget);
      expect(find.text('Days'), findsOneWidget);
      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.textContaining('swipe for earlier days'), findsOneWidget);
      expect(find.text('Private entries are included.'), findsOneWidget);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final range in MoodTrendRange.values) {
      final periodLabel = range.usesWeeklyPoints ? 'Weeks' : 'Days';
      testWidgets(
        'Given populated entries on a ${theme.brightness.name} phone, when ${_phoneRangeButton(range)} is selected, then the summary cards share one height',
        (tester) async {
          await _pumpMoodTrend(
            tester,
            size: _phone,
            entries: _trendEntries(),
            theme: theme,
          );

          if (range != MoodTrendRange.days30) {
            await tester.tap(find.text(_phoneRangeButton(range)));
            await tester.pumpAndSettle();
          }

          final summary = computeMoodTrend(
            entries: _trendEntries(),
            now: _now,
            range: range,
          ).summary;
          final avgCard = _phoneSummaryCard('Avg mood');
          final entriesCard = _phoneSummaryCard('Entries');
          final periodCard = _phoneSummaryCard(periodLabel);

          expect(find.text('Avg mood'), findsOneWidget);
          expect(find.text('Entries'), findsOneWidget);
          expect(find.text(periodLabel), findsOneWidget);
          expect(
            find.descendant(
              of: avgCard,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is MoodSwatch && widget.size == MoodSwatchSize.large,
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: entriesCard,
              matching: find.text('${summary.entryCount}'),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: periodCard,
              matching: find.text('${summary.periodsWithEntry}'),
            ),
            findsOneWidget,
          );

          final avgSize = tester.getSize(avgCard);
          final entriesSize = tester.getSize(entriesCard);
          final periodSize = tester.getSize(periodCard);
          expect(entriesSize.height, avgSize.height);
          expect(periodSize.height, avgSize.height);
          expect(entriesSize.width, avgSize.width);
          expect(periodSize.width, avgSize.width);

          final avgRect = tester.getRect(avgCard);
          final entriesRect = tester.getRect(entriesCard);
          final periodRect = tester.getRect(periodCard);
          expect(entriesRect.left - avgRect.right, 8);
          expect(periodRect.left - entriesRect.right, 8);

          expect(
            _phoneSummaryContentRect(tester, avgCard).center.dy,
            closeTo(avgRect.center.dy, 0.5),
          );
          expect(
            _phoneSummaryContentRect(tester, entriesCard).center.dy,
            closeTo(entriesRect.center.dy, 0.5),
          );
          expect(
            _phoneSummaryContentRect(tester, periodCard).center.dy,
            closeTo(periodRect.center.dy, 0.5),
          );
        },
      );
    }
  }

  testWidgets(
    'Given populated entries on desktop, when the mood trend builds, then desktop summary labels and chart title appear',
    (tester) async {
      await _pumpMoodTrend(tester, size: _desktop, entries: _trendEntries());

      expect(find.text('Average mood'), findsOneWidget);
      expect(find.text('Last 30 days, rounded'), findsOneWidget);
      expect(find.text('Entries, including private'), findsOneWidget);
      expect(find.text('Days with an entry'), findsOneWidget);
      expect(find.textContaining('Daily mood ·'), findsOneWidget);
      expect(
        find.text('No point means no entries, not an unknown mood'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given an empty journal, when the mood trend builds, then the empty copy shows and the range picker is hidden',
    (tester) async {
      await _pumpMoodTrend(tester, size: _phone, entries: const []);

      expect(find.text('No moods yet'), findsOneWidget);
      expect(find.text('30 days'), findsNothing);
    },
  );

  testWidgets(
    'Given entries outside the selected range, when the mood trend builds, then the range picker stays and the empty copy shows',
    (tester) async {
      await _pumpMoodTrend(
        tester,
        size: _phone,
        entries: [journalEntryFixture(localDateTime: '2020-01-01T10:00:00')],
      );

      expect(find.text('No moods yet'), findsOneWidget);
      expect(find.text('30 days'), findsOneWidget);
    },
  );

  testWidgets(
    'Given populated entries, when 90 days is selected, then weekly labels replace daily labels',
    (tester) async {
      await _pumpMoodTrend(tester, size: _desktop, entries: _trendEntries());

      await tester.tap(find.text('90 days'));
      await tester.pumpAndSettle();

      expect(find.text('Last 90 days, rounded'), findsOneWidget);
      expect(find.text('Weeks with an entry'), findsOneWidget);
      expect(find.textContaining('Weekly mood ·'), findsOneWidget);
      expect(
        find.text("One point per week: that week's average mood, rounded"),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a phone 90-day chart, when it builds, then the mood swatch y-axis is pinned and the chart does not scroll',
    (tester) async {
      await _pumpMoodTrend(tester, size: _phone, entries: _trendEntries());

      await tester.tap(find.text('90 days'));
      await tester.pumpAndSettle();

      final chart = tester.widget<TimeChart>(
        find.byKey(const Key('mood-trend-chart')),
      );
      expect(chart.pinYAxis, isTrue);
      expect(chart.pixelsPerDay, isNull);
      expect(chart.pinnedYAxis, isNotNull);

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is MoodSwatch && widget.size == MoodSwatchSize.chartAxis,
        ),
        findsNWidgets(5),
      );

      final scrollable = tester.widget<Scrollable>(
        find.descendant(
          of: find.byKey(const Key('mood-trend-chart')),
          matching: find.byType(Scrollable),
        ),
      );
      expect(scrollable.controller!.position.maxScrollExtent, 0);
    },
  );

  testWidgets(
    'Given a phone 30-day chart, when it builds, then horizontal scroll starts at the recent end',
    (tester) async {
      await _pumpMoodTrend(
        tester,
        size: _phone,
        entries: [
          for (var day = 1; day <= 20; day++)
            journalEntryFixture(
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T10:00:00',
              mood: 3,
            ),
        ],
      );

      final scrollable = tester.widget<Scrollable>(
        find.descendant(
          of: find.byKey(const Key('mood-trend-chart')),
          matching: find.byType(Scrollable),
        ),
      );
      final position = scrollable.controller!.position;
      expect(position.maxScrollExtent, greaterThan(0));
      expect(position.pixels, position.maxScrollExtent);
    },
  );

  testWidgets(
    'Given a 30-day chart on phone, when a point is tapped, then that day’s entries list appears and Back restores the trend',
    (tester) async {
      await _pumpMoodTrend(tester, size: _phone, entries: _trendEntries());

      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-14')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood-trend-period-list')), findsOneWidget);
      expect(find.text('Note'), findsOneWidget);
      expect(find.byKey(const Key('mood-trend-chart')), findsNothing);

      await tester.tap(find.byKey(const Key('mood-trend-back')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
      expect(find.text('30 days'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a weekly chart on desktop, when a point is tapped, then that week’s entries show in list and detail',
    (tester) async {
      await _pumpMoodTrend(tester, size: _desktop, entries: _trendEntries());

      await tester.tap(find.text('90 days'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-08')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('mood-trend-period-list-pane')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('mood-trend-period-detail')), findsOneWidget);
      expect(find.text('Note'), findsWidgets);
    },
  );

  testWidgets(
    'Given a private entry in the selected day on desktop, when the list row is shown, then detail stays covered until Show Content',
    (tester) async {
      final entries = [
        journalEntryFixture(localDateTime: '2026-11-14T08:00:00', mood: 4),
        JournalEntry.restore(
          id: 'private-day',
          subject: 'Secret',
          mood: 2,
          text: 'hidden',
          private: true,
          localDateTime: '2026-11-14T20:00:00',
          createdAt: DateTime.parse('2026-11-14T20:00:00'),
        ),
      ];
      await _pumpMoodTrend(tester, size: _desktop, entries: entries);

      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-14')));
      await tester.pumpAndSettle();

      expect(find.text('Private entry'), findsWidgets);
      expect(find.text('Secret'), findsNothing);
      expect(find.byKey(const Key('journal-private-cover')), findsOneWidget);

      await tester.tap(find.text('Show Content'));
      await tester.pumpAndSettle();

      expect(find.text('Secret'), findsWidgets);
    },
  );

  testWidgets(
    'Given a selected day on phone, when a row is tapped, then onOpenEntry runs',
    (tester) async {
      JournalEntry? opened;
      await _pumpMoodTrend(
        tester,
        size: _phone,
        entries: _trendEntries(),
        onOpenEntry: (entry) => opened = entry,
      );

      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-14')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();

      expect(opened?.id, '2026-11-14T08:00:00');
    },
  );

  testWidgets(
    'Given desktop period detail, when the selected entry leaves the list, then another entry is shown',
    (tester) async {
      final kept = JournalEntry.restore(
        id: 'kept',
        subject: 'Kept note',
        mood: 3,
        text: 'stay',
        private: false,
        localDateTime: '2026-11-14T08:00:00',
        createdAt: DateTime.parse('2026-11-14T08:00:00'),
      );
      final removed = JournalEntry.restore(
        id: 'removed',
        subject: 'Removed note',
        mood: 4,
        text: 'gone',
        private: false,
        localDateTime: '2026-11-14T20:00:00',
        createdAt: DateTime.parse('2026-11-14T20:00:00'),
      );
      await _pumpMoodTrend(tester, size: _desktop, entries: [kept, removed]);

      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-14')));
      await tester.pumpAndSettle();
      expect(find.text('Removed note'), findsWidgets);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MoodTrend(
              entries: [kept],
              watchFailed: false,
              clock: () => _now,
              desktop: true,
              onWrite: () {},
              onOpenEntry: (_) {},
              onEditEntry: (_) {},
              onTogglePrivacy: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kept note'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Given a selected day with no remaining entries, when the list updates, then the trend returns',
    (tester) async {
      final nov14 = JournalEntry.restore(
        id: 'nov14',
        subject: 'Nov 14',
        mood: 3,
        text: 'a',
        private: false,
        localDateTime: '2026-11-14T10:00:00',
        createdAt: DateTime.parse('2026-11-14T10:00:00'),
      );
      final nov10 = journalEntryFixture(localDateTime: '2026-11-10T10:00:00');
      await _pumpMoodTrend(tester, size: _desktop, entries: [nov14, nov10]);

      await tester.tap(find.byKey(const Key('mood-chart-point-2026-11-14')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('mood-trend-period-detail')), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MoodTrend(
              entries: [nov10],
              watchFailed: false,
              clock: () => _now,
              desktop: true,
              onWrite: () {},
              onOpenEntry: (_) {},
              onEditEntry: (_) {},
              onTogglePrivacy: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood-trend-period-detail')), findsNothing);
      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
    },
  );

  testWidgets(
    'Given populated entries, when 1 year is selected, then weekly labels replace daily labels',
    (tester) async {
      await _pumpMoodTrend(tester, size: _desktop, entries: _trendEntries());

      await tester.tap(find.text('1 year'));
      await tester.pumpAndSettle();

      expect(find.text('Last year, rounded'), findsOneWidget);
      expect(find.text('Weeks with an entry'), findsOneWidget);
      expect(find.textContaining('Weekly mood ·'), findsOneWidget);
      expect(
        find.text("One point per week: that week's average mood, rounded"),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given the dark theme on phone, when the mood trend builds, then the chart still appears',
    (tester) async {
      await _pumpMoodTrend(
        tester,
        size: _phone,
        entries: _trendEntries(),
        theme: AppTheme.dark,
      );

      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
    },
  );

  testWidgets(
    'Given chart points on phone, when the mood trend builds, then mood swatches use the chart point size',
    (tester) async {
      await _pumpMoodTrend(tester, size: _phone, entries: _trendEntries());

      final point = find.byKey(const Key('mood-chart-point-2026-11-14'));
      expect(point, findsOneWidget);
      expect(tester.getSize(point), const Size.square(kTimeChartMoodPointSize));

      final swatch = tester.widget<MoodSwatch>(
        find.descendant(of: point, matching: find.byType(MoodSwatch)),
      );
      expect(swatch.size, MoodSwatchSize.chartPoint);
    },
  );

  testWidgets(
    'Given populated entries, when the mood trend chart builds, then the series uses outline',
    (tester) async {
      await _pumpMoodTrend(tester, size: _desktop, entries: _trendEntries());

      final chart = tester.widget<TimeChart>(
        find.byKey(const Key('mood-trend-chart')),
      );
      expect(chart.seriesColor, AppTheme.light.colorScheme.outline);
    },
  );

  group('moodTrendChartTicks', () {
    test('Given the mock-up 30-day clock, when ticks build, then labels match phone and desktop', () {
      expect(
        _tickLabels(range: MoodTrendRange.days30, now: _now, desktop: true),
        ['Oct 18', 'Oct 25', 'Nov 1', 'Nov 8', 'Nov 14'],
      );
      expect(
        _tickLabels(range: MoodTrendRange.days30, now: _now, desktop: false),
        ['Oct 18', 'Oct 25', 'Nov 1', 'Nov 8', 'Nov 14'],
      );
    });

    test('Given the mock-up 90-day clock, when ticks build, then desktop includes the range start', () {
      expect(
        _tickLabels(range: MoodTrendRange.days90, now: _now, desktop: true),
        ['Aug 17', 'Sep', 'Oct', 'Nov'],
      );
      expect(
        _tickLabels(range: MoodTrendRange.days90, now: _now, desktop: false),
        ['Sep', 'Oct', 'Nov'],
      );
    });

    test('Given the mock-up 1-year clock, when ticks build, then every-other-month labels match', () {
      const labels = ['Dec', 'Feb', 'Apr', 'Jun', 'Aug', 'Oct'];
      expect(
        _tickLabels(range: MoodTrendRange.year1, now: _now, desktop: true),
        labels,
      );
      expect(
        _tickLabels(range: MoodTrendRange.year1, now: _now, desktop: false),
        labels,
      );
    });

    test('Given a 30-day range at year end, when ticks build, then weekly labels include today', () {
      final christmas = DateTime(2026, 12, 25, 12);
      expect(
        _tickLabels(
          range: MoodTrendRange.days30,
          now: christmas,
          desktop: true,
        ),
        ['Nov 28', 'Dec 5', 'Dec 12', 'Dec 19', 'Dec 25'],
      );
    });
  });
}
