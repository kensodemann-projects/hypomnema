import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/ui/mood_trend.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/viewport.dart';

final _now = DateTime(2026, 11, 14, 12);
const _phone = Size(kDesktopLayoutMinWidth - 200, 800);
const _desktop = Size(kDesktopLayoutMinWidth + 400, 800);

JournalEntry _entry(String localDateTime, {int mood = 3}) {
  return JournalEntry.restore(
    id: localDateTime,
    subject: 'Note',
    mood: mood,
    text: 'hello',
    private: false,
    localDateTime: localDateTime,
    createdAt: DateTime.parse(localDateTime),
  );
}

List<JournalEntry> _trendEntries() => [
  _entry('2026-11-14T08:00:00', mood: 4),
  _entry('2026-11-10T10:00:00', mood: 2),
  _entry('2026-11-03T10:00:00', mood: 5),
];

Future<void> _pumpMoodTrend(
  WidgetTester tester, {
  required Size size,
  required List<JournalEntry>? entries,
  bool watchFailed = false,
  ThemeData? theme,
}) async {
  setLogicalViewportSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.light,
      home: Scaffold(
        body: MoodTrend(
          entries: entries,
          watchFailed: watchFailed,
          clock: () => _now,
          desktop: size.width > kDesktopLayoutMinWidth,
          onWrite: () {},
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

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
        entries: [_entry('2020-01-01T10:00:00')],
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
    'Given a phone 30-day chart, when it builds, then horizontal scroll starts at the recent end',
    (tester) async {
      await _pumpMoodTrend(
        tester,
        size: _phone,
        entries: [
          for (var day = 1; day <= 20; day++)
            _entry(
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
}
