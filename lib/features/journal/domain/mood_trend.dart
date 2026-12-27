import 'package:hypomnema/features/journal/domain/journal_entry.dart';

enum MoodTrendRange { days30, days90, year1 }

extension MoodTrendRangeDays on MoodTrendRange {
  int get inclusiveDayCount => switch (this) {
    MoodTrendRange.days30 => 30,
    MoodTrendRange.days90 => 90,
    MoodTrendRange.year1 => 365,
  };

  bool get usesWeeklyPoints => switch (this) {
    MoodTrendRange.days30 => false,
    MoodTrendRange.days90 => true,
    MoodTrendRange.year1 => true,
  };
}

class MoodTrendChartBounds {
  const MoodTrendChartBounds({
    required this.rangeStart,
    required this.rangeEnd,
    required this.axisStart,
    required this.axisEnd,
  });

  final DateTime rangeStart;
  final DateTime rangeEnd;
  final DateTime axisStart;
  final DateTime axisEnd;
}

class MoodTrendPoint {
  const MoodTrendPoint({required this.date, required this.mood});

  final DateTime date;
  final int mood;
}

class MoodTrendSummary {
  const MoodTrendSummary({
    required this.averageMood,
    required this.entryCount,
    required this.periodsWithEntry,
  });

  final int averageMood;
  final int entryCount;
  final int periodsWithEntry;
}

class MoodTrendResult {
  const MoodTrendResult({
    required this.bounds,
    required this.points,
    required this.connectToNext,
    required this.summary,
  });

  final MoodTrendChartBounds bounds;
  final List<MoodTrendPoint> points;
  final List<bool> connectToNext;
  final MoodTrendSummary summary;
}

MoodTrendResult computeMoodTrend({
  required List<JournalEntry> entries,
  required DateTime now,
  required MoodTrendRange range,
}) {
  final today = _calendarDay(now.toLocal());
  final rangeStart = DateTime(
    today.year,
    today.month,
    today.day - (range.inclusiveDayCount - 1),
  );
  final inRange = _entriesInRange(
    entries: entries,
    rangeStart: rangeStart,
    rangeEnd: today,
  );

  final points = range.usesWeeklyPoints
      ? _weeklyPoints(inRange, rangeStart: rangeStart, rangeEnd: today)
      : _dailyPoints(inRange);

  final connectToNext = range.usesWeeklyPoints
      ? _weeklyConnectToNext(points)
      : _dailyConnectToNext(points);

  final averageMood = inRange.isEmpty
      ? 0
      : _roundMood(
          inRange.map((e) => e.mood).reduce((a, b) => a + b) / inRange.length,
        );

  return MoodTrendResult(
    bounds: MoodTrendChartBounds(
      rangeStart: rangeStart,
      rangeEnd: today,
      axisStart: _chartAxisStart(range: range, rangeStart: rangeStart),
      axisEnd: DateTime(today.year, today.month, today.day + 1),
    ),
    points: points,
    connectToNext: connectToNext,
    summary: MoodTrendSummary(
      averageMood: averageMood,
      entryCount: inRange.length,
      periodsWithEntry: points.length,
    ),
  );
}

List<JournalEntry> moodTrendEntriesForDay({
  required List<JournalEntry> entries,
  required DateTime now,
  required MoodTrendRange range,
  required DateTime day,
}) {
  final today = _calendarDay(now.toLocal());
  final rangeStart = DateTime(
    today.year,
    today.month,
    today.day - (range.inclusiveDayCount - 1),
  );
  final target = _calendarDay(day);
  return _newestFirst(
    _entriesInRange(
      entries: entries,
      rangeStart: rangeStart,
      rangeEnd: today,
    ).where((entry) => _calendarDayFromEntry(entry) == target),
  );
}

List<JournalEntry> moodTrendEntriesForWeek({
  required List<JournalEntry> entries,
  required DateTime now,
  required MoodTrendRange range,
  required DateTime weekSunday,
}) {
  final today = _calendarDay(now.toLocal());
  final rangeStart = DateTime(
    today.year,
    today.month,
    today.day - (range.inclusiveDayCount - 1),
  );
  final sunday = _sunday(_calendarDay(weekSunday));
  final saturday = DateTime(sunday.year, sunday.month, sunday.day + 6);
  return _newestFirst(
    _entriesInRange(
      entries: entries,
      rangeStart: rangeStart,
      rangeEnd: today,
    ).where((entry) {
      final date = _calendarDayFromEntry(entry);
      return !date.isBefore(sunday) && !date.isAfter(saturday);
    }),
  );
}

List<JournalEntry> _entriesInRange({
  required List<JournalEntry> entries,
  required DateTime rangeStart,
  required DateTime rangeEnd,
}) {
  return [
    for (final entry in entries)
      if (!_calendarDayFromEntry(entry).isBefore(rangeStart) &&
          !_calendarDayFromEntry(entry).isAfter(rangeEnd))
        entry,
  ];
}

List<MoodTrendPoint> _dailyPoints(List<JournalEntry> inRange) {
  final byDay = <DateTime, List<int>>{};
  for (final entry in inRange) {
    final day = _calendarDayFromEntry(entry);
    byDay.putIfAbsent(day, () => []).add(entry.mood);
  }
  final days = byDay.keys.toList()..sort();
  return [
    for (final day in days)
      MoodTrendPoint(date: day, mood: _roundMood(_mean(byDay[day]!))),
  ];
}

List<MoodTrendPoint> _weeklyPoints(
  List<JournalEntry> inRange, {
  required DateTime rangeStart,
  required DateTime rangeEnd,
}) {
  final bySunday = <DateTime, List<int>>{};
  for (final entry in inRange) {
    final sunday = _sunday(_calendarDayFromEntry(entry));
    bySunday.putIfAbsent(sunday, () => []).add(entry.mood);
  }
  var sunday = _sunday(rangeStart);
  final lastSunday = _sunday(rangeEnd);
  final points = <MoodTrendPoint>[];
  while (!sunday.isAfter(lastSunday)) {
    final moods = bySunday[sunday];
    if (moods != null && moods.isNotEmpty) {
      points.add(MoodTrendPoint(date: sunday, mood: _roundMood(_mean(moods))));
    }
    sunday = DateTime(sunday.year, sunday.month, sunday.day + 7);
  }
  return points;
}

List<bool> _dailyConnectToNext(List<MoodTrendPoint> points) {
  if (points.isEmpty) {
    return const [];
  }
  final connect = List<bool>.filled(points.length, false);
  for (var index = 0; index < points.length - 1; index++) {
    final gap =
        points[index + 1].date.difference(points[index].date).inDays - 1;
    connect[index] = gap < 7;
  }
  return connect;
}

List<bool> _weeklyConnectToNext(List<MoodTrendPoint> points) {
  if (points.isEmpty) {
    return const [];
  }
  final connect = List<bool>.filled(points.length, false);
  for (var index = 0; index < points.length - 1; index++) {
    final nextWeek = DateTime(
      points[index].date.year,
      points[index].date.month,
      points[index].date.day + 7,
    );
    connect[index] = _sameDay(nextWeek, points[index + 1].date);
  }
  return connect;
}

List<JournalEntry> _newestFirst(Iterable<JournalEntry> entries) {
  final list = entries.toList()
    ..sort((a, b) => b.localDateTime.compareTo(a.localDateTime));
  return list;
}

DateTime _calendarDay(DateTime local) {
  return DateTime(local.year, local.month, local.day);
}

DateTime _calendarDayFromEntry(JournalEntry entry) {
  return _calendarDay(DateTime.parse(entry.localDateTime));
}

DateTime _sunday(DateTime localDay) {
  return DateTime(
    localDay.year,
    localDay.month,
    localDay.day - (localDay.weekday % 7),
  );
}

DateTime _chartAxisStart({
  required MoodTrendRange range,
  required DateTime rangeStart,
}) {
  final beforeRange = DateTime(
    rangeStart.year,
    rangeStart.month,
    rangeStart.day - 1,
  );
  if (!range.usesWeeklyPoints) {
    return beforeRange;
  }
  final firstWeekSunday = _sunday(rangeStart);
  if (firstWeekSunday.isBefore(beforeRange)) {
    return firstWeekSunday;
  }
  return beforeRange;
}

double _mean(List<int> values) {
  return values.reduce((a, b) => a + b) / values.length;
}

int _roundMood(double average) {
  return average.round();
}

bool _sameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
