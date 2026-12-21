import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

/// One reconstructed history item: a judged period or a change marker.
class JournalingHistoryItem {
  const JournalingHistoryItem.period({
    required this.startDate,
    required this.endDate,
    required this.entryCount,
    required this.verdict,
    required this.current,
    required this.count,
    required this.period,
    required this.settingStartDate,
  }) : isMarker = false,
       effectiveDate = null;

  const JournalingHistoryItem.marker({
    required this.count,
    required this.period,
    required this.effectiveDate,
  }) : isMarker = true,
       startDate = null,
       endDate = null,
       entryCount = null,
       verdict = null,
       current = false,
       settingStartDate = null;

  final bool isMarker;
  final String? startDate;
  final String? endDate;
  final int? entryCount;
  final PeriodVerdict? verdict;
  final bool current;
  final int count;
  final JournalingPeriod period;
  final String? effectiveDate;

  /// Local day the period type that judged this row began.
  ///
  /// A count-only change keeps this day. A larger-to-smaller change moves it
  /// to the change day. Null on a marker.
  final String? settingStartDate;
}

/// Periods, markers, current count, and streaks reconstructed from a goal.
class JournalingGoalHistory {
  const JournalingGoalHistory({
    required this.items,
    required this.currentEntryCount,
    required this.currentStreak,
    required this.longestStreak,
  });

  /// Oldest first. Markers sit at each change.
  final List<JournalingHistoryItem> items;
  final int currentEntryCount;
  final int currentStreak;
  final int longestStreak;
}

/// Inclusive leftover or interrupted days named by history and the change preview.
class JournalingGoalDateRange {
  const JournalingGoalDateRange({
    required this.startDate,
    required this.endDate,
  });

  final String startDate;
  final String endDate;
}

/// The local day the current setting took effect.
String journalingGoalSettingStart(JournalingGoal goal) {
  if (goal.changes.isEmpty) {
    return goal.startDate;
  }
  return goal.changes.last.effectiveDate;
}

/// Old-period days before [newPeriodKind] begins, clamped to the setting start.
JournalingGoalDateRange? journalingGoalLeftoverRange({
  required String changeDate,
  required JournalingPeriod oldPeriodKind,
  required JournalingPeriod newPeriodKind,
  required String goalStartDate,
  required String settingStart,
}) {
  final oldPeriod = calendarPeriodContaining(
    date: changeDate,
    period: oldPeriodKind,
  );
  final newPeriod = calendarPeriodContaining(
    date: changeDate,
    period: newPeriodKind,
  );
  final leftoverEnd = _addDays(newPeriod.startDate, -1);
  final leftoverStart = _laterDate(
    oldPeriod.startDate,
    _laterDate(goalStartDate, settingStart),
  );
  if (leftoverStart.compareTo(leftoverEnd) > 0 ||
      leftoverStart.compareTo(oldPeriod.endDate) > 0) {
    return null;
  }
  return JournalingGoalDateRange(
    startDate: leftoverStart,
    endDate: leftoverEnd.compareTo(oldPeriod.endDate) < 0
        ? leftoverEnd
        : oldPeriod.endDate,
  );
}

/// Old-period days through the day before [changeDate], clamped to the setting start.
JournalingGoalDateRange? journalingGoalInterruptedRange({
  required String changeDate,
  required JournalingPeriod oldPeriodKind,
  required String goalStartDate,
  required String settingStart,
}) {
  final interruptedEnd = _addDays(changeDate, -1);
  final oldPeriod = calendarPeriodContaining(
    date: changeDate,
    period: oldPeriodKind,
  );
  final interruptedStart = _laterDate(
    oldPeriod.startDate,
    _laterDate(goalStartDate, settingStart),
  );
  if (interruptedStart.compareTo(interruptedEnd) > 0) {
    return null;
  }
  return JournalingGoalDateRange(
    startDate: interruptedStart,
    endDate: interruptedEnd,
  );
}

/// Judges every period from the goal start through today under the setting
/// that owned it. An unchanged goal matches [judgeCalendarPeriods].
JournalingGoalHistory judgeJournalingGoalHistory({
  required JournalingGoal goal,
  required DateTime now,
  required List<String> entryDates,
}) {
  final local = now.toLocal();
  final today = _formatDate(local);
  if (today.compareTo(goal.startDate) < 0) {
    return const JournalingGoalHistory(
      items: [],
      currentEntryCount: 0,
      currentStreak: 0,
      longestStreak: 0,
    );
  }

  final dates = [for (final date in entryDates) _formatDate(_parseDate(date))];
  if (goal.changes.isEmpty) {
    return _unchangedHistory(goal: goal, now: local, entryDates: dates);
  }

  final spans = _spans(goal);
  final items = <JournalingHistoryItem>[];
  var eligibleFrom = goal.startDate;
  List<JournalingHistoryItem> currentPeriods = const [];

  for (var i = 0; i < spans.length; i++) {
    final span = spans[i];
    final isCurrent = i == spans.length - 1;
    if (isCurrent) {
      currentPeriods = _currentSpanPeriods(
        goal: goal,
        span: span,
        today: today,
        now: local,
        entryDates: dates,
        eligibleFrom: eligibleFrom,
      );
      items.addAll(currentPeriods);
      break;
    }

    final next = spans[i + 1];
    items.addAll(
      _pastSpanPeriods(
        goal: goal,
        span: span,
        next: next,
        entryDates: dates,
        eligibleFrom: eligibleFrom,
      ),
    );
    items.add(
      JournalingHistoryItem.marker(
        count: next.count,
        period: next.period,
        effectiveDate: next.from,
      ),
    );
    eligibleFrom = _eligibleFromAfterChange(
      previousEligibleFrom: eligibleFrom,
      previousPeriod: span.period,
      nextPeriod: next.period,
      changeDate: next.from,
      goalStartDate: goal.startDate,
    );
  }

  final currentOnly = [
    for (final item in currentPeriods)
      if (!item.isMarker)
        JudgedPeriod(
          startDate: item.startDate!,
          endDate: item.endDate!,
          entryCount: item.entryCount!,
          verdict: item.verdict!,
          current: item.current,
        ),
  ];
  final streaks = _streaks(currentOnly);
  var currentEntryCount = 0;
  for (final item in currentPeriods) {
    if (item.current) {
      currentEntryCount = item.entryCount ?? 0;
      break;
    }
  }
  return JournalingGoalHistory(
    items: items,
    currentEntryCount: currentEntryCount,
    currentStreak: streaks.current,
    longestStreak: streaks.longest,
  );
}

JournalingGoalHistory _unchangedHistory({
  required JournalingGoal goal,
  required DateTime now,
  required List<String> entryDates,
}) {
  final judgment = judgeCalendarPeriods(
    count: goal.count,
    period: goal.period,
    startDate: goal.startDate,
    now: now,
    entryDates: entryDates,
  );
  var currentEntryCount = 0;
  for (final period in judgment.periods) {
    if (period.current) {
      currentEntryCount = period.entryCount;
      break;
    }
  }
  return JournalingGoalHistory(
    items: [
      for (final period in judgment.periods)
        JournalingHistoryItem.period(
          startDate: period.startDate,
          endDate: period.endDate,
          entryCount: period.entryCount,
          verdict: period.verdict,
          current: period.current,
          count: goal.count,
          period: goal.period,
          settingStartDate: goal.startDate,
        ),
    ],
    currentEntryCount: currentEntryCount,
    currentStreak: judgment.currentStreak,
    longestStreak: judgment.longestStreak,
  );
}

class _Span {
  const _Span({required this.count, required this.period, required this.from});

  final int count;
  final JournalingPeriod period;
  final String from;
}

List<_Span> _spans(JournalingGoal goal) {
  return [
    for (final change in goal.changes)
      _Span(
        count: change.count,
        period: change.period,
        from: change.effectiveDate,
      ),
  ];
}

int _periodRank(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 0,
    JournalingPeriod.week => 1,
    JournalingPeriod.month => 2,
  };
}

String _eligibleFromAfterChange({
  required String previousEligibleFrom,
  required JournalingPeriod previousPeriod,
  required JournalingPeriod nextPeriod,
  required String changeDate,
  required String goalStartDate,
}) {
  final previousRank = _periodRank(previousPeriod);
  final nextRank = _periodRank(nextPeriod);
  if (nextRank < previousRank) {
    return changeDate;
  }
  if (nextRank > previousRank) {
    return goalStartDate;
  }
  return previousEligibleFrom;
}

List<JournalingHistoryItem> _pastSpanPeriods({
  required JournalingGoal goal,
  required _Span span,
  required _Span next,
  required List<String> entryDates,
  required String eligibleFrom,
}) {
  final changeDate = next.from;
  final previousRank = _periodRank(span.period);
  final nextRank = _periodRank(next.period);
  if (previousRank == nextRank) {
    return _countOnlyPastPeriods(
      goal: goal,
      span: span,
      changeDate: changeDate,
      entryDates: entryDates,
      eligibleFrom: eligibleFrom,
    );
  }
  if (nextRank > previousRank) {
    return _smallerToLargerPastPeriods(
      goal: goal,
      span: span,
      next: next,
      entryDates: entryDates,
      eligibleFrom: eligibleFrom,
    );
  }
  return _largerToSmallerPastPeriods(
    goal: goal,
    span: span,
    changeDate: changeDate,
    entryDates: entryDates,
    eligibleFrom: eligibleFrom,
  );
}

List<JournalingHistoryItem> _countOnlyPastPeriods({
  required JournalingGoal goal,
  required _Span span,
  required String changeDate,
  required List<String> entryDates,
  required String eligibleFrom,
}) {
  final containing = calendarPeriodContaining(
    date: changeDate,
    period: span.period,
  );
  final lastDay = _addDays(containing.startDate, -1);
  if (lastDay.compareTo(span.from) < 0 ||
      lastDay.compareTo(goal.startDate) < 0) {
    return const [];
  }
  return _judgedSpanPeriods(
    goal: goal,
    span: span,
    fromDate: span.from,
    throughDate: lastDay,
    entryDates: entryDates,
    eligibleFrom: eligibleFrom,
    markCurrent: false,
  );
}

List<JournalingHistoryItem> _smallerToLargerPastPeriods({
  required JournalingGoal goal,
  required _Span span,
  required _Span next,
  required List<String> entryDates,
  required String eligibleFrom,
}) {
  final changeDate = next.from;
  final completedThrough = _addDays(changeDate, -1);
  final items = <JournalingHistoryItem>[];
  if (completedThrough.compareTo(span.from) >= 0 &&
      completedThrough.compareTo(goal.startDate) >= 0) {
    items.addAll(
      _judgedSpanPeriods(
        goal: goal,
        span: span,
        fromDate: span.from,
        throughDate: completedThrough,
        entryDates: entryDates,
        eligibleFrom: eligibleFrom,
        markCurrent: false,
      ),
    );
  }

  final leftover = journalingGoalLeftoverRange(
    changeDate: changeDate,
    oldPeriodKind: span.period,
    newPeriodKind: next.period,
    goalStartDate: goal.startDate,
    settingStart: span.from,
  );
  if (leftover != null) {
    items.add(
      _interruptedItem(
        startDate: leftover.startDate,
        endDate: leftover.endDate,
        count: span.count,
        period: span.period,
        entryDates: entryDates,
        eligibleFrom: eligibleFrom,
        goalStartDate: goal.startDate,
        settingStartDate: eligibleFrom,
      ),
    );
  }
  return items;
}

List<JournalingHistoryItem> _largerToSmallerPastPeriods({
  required JournalingGoal goal,
  required _Span span,
  required String changeDate,
  required List<String> entryDates,
  required String eligibleFrom,
}) {
  final oldPeriod = calendarPeriodContaining(
    date: changeDate,
    period: span.period,
  );
  final completedThrough = _addDays(oldPeriod.startDate, -1);
  final items = <JournalingHistoryItem>[];
  if (completedThrough.compareTo(span.from) >= 0 &&
      completedThrough.compareTo(goal.startDate) >= 0) {
    items.addAll(
      _judgedSpanPeriods(
        goal: goal,
        span: span,
        fromDate: span.from,
        throughDate: completedThrough,
        entryDates: entryDates,
        eligibleFrom: eligibleFrom,
        markCurrent: false,
      ),
    );
  }

  final interrupted = journalingGoalInterruptedRange(
    changeDate: changeDate,
    oldPeriodKind: span.period,
    goalStartDate: goal.startDate,
    settingStart: span.from,
  );
  if (interrupted != null) {
    items.add(
      _interruptedItem(
        startDate: interrupted.startDate,
        endDate: interrupted.endDate,
        count: span.count,
        period: span.period,
        entryDates: entryDates,
        eligibleFrom: eligibleFrom,
        goalStartDate: goal.startDate,
        settingStartDate: eligibleFrom,
      ),
    );
  }
  return items;
}

List<JournalingHistoryItem> _currentSpanPeriods({
  required JournalingGoal goal,
  required _Span span,
  required String today,
  required DateTime now,
  required List<String> entryDates,
  required String eligibleFrom,
}) {
  return _judgedSpanPeriods(
    goal: goal,
    span: span,
    fromDate: span.from,
    throughDate: today,
    now: now,
    entryDates: entryDates,
    eligibleFrom: eligibleFrom,
    markCurrent: true,
  );
}

List<JournalingHistoryItem> _judgedSpanPeriods({
  required JournalingGoal goal,
  required _Span span,
  required String fromDate,
  required String throughDate,
  DateTime? now,
  required List<String> entryDates,
  required String eligibleFrom,
  required bool markCurrent,
}) {
  final firstPeriod = calendarPeriodContaining(
    date: fromDate.compareTo(goal.startDate) < 0 ? goal.startDate : fromDate,
    period: span.period,
  );
  final engineStart = _engineStartDate(
    goalStartDate: eligibleFrom,
    firstPeriodStart: firstPeriod.startDate,
  );
  final eligibleDates = [
    for (final date in entryDates)
      if (date.compareTo(eligibleFrom) >= 0) date,
  ];
  final judgment = judgeCalendarPeriods(
    count: span.count,
    period: span.period,
    startDate: engineStart,
    now: now ?? _noon(_addDays(throughDate, 1)),
    entryDates: eligibleDates,
  );
  final today = markCurrent ? throughDate : null;
  final currentBounds = today == null
      ? null
      : calendarPeriodContaining(date: today, period: span.period);
  return [
    for (final period in judgment.periods)
      if (period.endDate.compareTo(fromDate) >= 0 &&
          period.startDate.compareTo(throughDate) <= 0 &&
          (markCurrent || period.endDate.compareTo(throughDate) <= 0))
        JournalingHistoryItem.period(
          startDate: period.startDate,
          endDate: period.endDate,
          entryCount: period.entryCount,
          verdict: period.verdict,
          current:
              markCurrent &&
              currentBounds != null &&
              period.startDate == currentBounds.startDate,
          count: span.count,
          period: span.period,
          settingStartDate: eligibleFrom,
        ),
  ];
}

JournalingHistoryItem _interruptedItem({
  required String startDate,
  required String endDate,
  required int count,
  required JournalingPeriod period,
  required List<String> entryDates,
  required String eligibleFrom,
  required String goalStartDate,
  required String settingStartDate,
}) {
  return JournalingHistoryItem.period(
    startDate: startDate,
    endDate: endDate,
    entryCount: _countEntries(
      entryDates: entryDates,
      fromDate: _laterDate(eligibleFrom, goalStartDate),
      startDate: startDate,
      endDate: endDate,
    ),
    verdict: PeriodVerdict.interrupted,
    current: false,
    count: count,
    period: period,
    settingStartDate: settingStartDate,
  );
}

String _engineStartDate({
  required String goalStartDate,
  required String firstPeriodStart,
}) {
  if (goalStartDate.compareTo(firstPeriodStart) > 0) {
    return goalStartDate;
  }
  return firstPeriodStart;
}

({int current, int longest}) _streaks(List<JudgedPeriod> periods) {
  var running = 0;
  var longest = 0;
  for (final period in periods) {
    switch (period.verdict) {
      case PeriodVerdict.met:
        running += 1;
        if (running > longest) {
          longest = running;
        }
      case PeriodVerdict.missed:
        running = 0;
      case PeriodVerdict.partial:
      case PeriodVerdict.inProgress:
      case PeriodVerdict.interrupted:
        break;
    }
  }
  return (current: running, longest: longest);
}

int _countEntries({
  required List<String> entryDates,
  required String fromDate,
  required String startDate,
  required String endDate,
}) {
  var count = 0;
  for (final date in entryDates) {
    if (date.compareTo(fromDate) < 0) {
      continue;
    }
    if (date.compareTo(startDate) < 0) {
      continue;
    }
    if (date.compareTo(endDate) > 0) {
      continue;
    }
    count += 1;
  }
  return count;
}

String _laterDate(String a, String b) => a.compareTo(b) >= 0 ? a : b;

DateTime _noon(String date) {
  final parsed = _parseDate(date);
  return DateTime(parsed.year, parsed.month, parsed.day, 12);
}

String _addDays(String date, int days) {
  final parsed = _parseDate(date);
  return _formatDate(DateTime(parsed.year, parsed.month, parsed.day + days));
}

DateTime _parseDate(String value) {
  return DateTime(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5, 7)),
    int.parse(value.substring(8, 10)),
  );
}

String _formatDate(DateTime dt) {
  String two(int value) => value.toString().padLeft(2, '0');
  final year = dt.year.toString().padLeft(4, '0');
  return '$year-${two(dt.month)}-${two(dt.day)}';
}
