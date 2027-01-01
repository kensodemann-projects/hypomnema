import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';

void main() {
  test('Given two wall-clock times on the same date, when the calendar date is taken, then both return that YYYY-MM-DD', () {
    // Given
    const early = '2026-12-04T00:30:00';
    const late = '2026-12-04T23:30:00';

    // When
    final earlyDate = calendarDateFromDateTime(early);
    final lateDate = calendarDateFromDateTime(late);

    // Then
    expect(earlyDate, '2026-12-04');
    expect(lateDate, '2026-12-04');
  });

  test('Given a calendar date, when the day period is resolved, then start and end are that date', () {
    // Given, when
    final period = calendarPeriodContaining(
      date: '2026-12-04',
      period: JournalingPeriod.day,
    );

    // Then
    expect(period.startDate, '2026-12-04');
    expect(period.endDate, '2026-12-04');
  });

  test('Given Friday, Sunday, and Saturday in the same week, when the week period is resolved, then all share Sunday through Saturday', () {
    // Given, when
    final friday = calendarPeriodContaining(
      date: '2026-12-04',
      period: JournalingPeriod.week,
    );
    final sunday = calendarPeriodContaining(
      date: '2026-11-29',
      period: JournalingPeriod.week,
    );
    final saturday = calendarPeriodContaining(
      date: '2026-12-05',
      period: JournalingPeriod.week,
    );

    // Then
    expect(friday.startDate, '2026-11-29');
    expect(friday.endDate, '2026-12-05');
    expect(sunday.startDate, '2026-11-29');
    expect(sunday.endDate, '2026-12-05');
    expect(saturday.startDate, '2026-11-29');
    expect(saturday.endDate, '2026-12-05');
  });

  test('Given the following Sunday, when the week period is resolved, then it starts a new week', () {
    // Given, when
    final nextSunday = calendarPeriodContaining(
      date: '2026-12-06',
      period: JournalingPeriod.week,
    );

    // Then
    expect(nextSunday.startDate, '2026-12-06');
    expect(nextSunday.endDate, '2026-12-12');
  });

  test('Given New Year Day, when the week period is resolved, then it runs from the prior Sunday through the following Saturday', () {
    // Given, when
    final week = calendarPeriodContaining(
      date: '2026-01-01',
      period: JournalingPeriod.week,
    );

    // Then
    expect(week.startDate, '2025-12-28');
    expect(week.endDate, '2026-01-03');
  });

  test('Given a date in December, when the month period is resolved, then it runs from the first through the last day', () {
    // Given, when
    final december = calendarPeriodContaining(
      date: '2026-12-09',
      period: JournalingPeriod.month,
    );

    // Then
    expect(december.startDate, '2026-12-01');
    expect(december.endDate, '2026-12-31');
  });

  test('Given mid-February in a leap year and a common year, when the month period is resolved, then the end is the last day', () {
    // Given, when
    final leap = calendarPeriodContaining(
      date: '2024-02-15',
      period: JournalingPeriod.month,
    );
    final common = calendarPeriodContaining(
      date: '2025-02-15',
      period: JournalingPeriod.month,
    );

    // Then
    expect(leap.startDate, '2024-02-01');
    expect(leap.endDate, '2024-02-29');
    expect(common.startDate, '2025-02-01');
    expect(common.endDate, '2025-02-28');
  });

  test('Given a spring-forward gap wall clock 2027-03-14T02:30:00, when the calendar date is taken, then that date is returned', () {
    expect(calendarDateFromDateTime('2027-03-14T02:30:00'), '2027-03-14');
  });

  test('Given a DateTime that is not a real stored wall-clock value, when the calendar date is taken, then InvalidCalendarDateException is thrown', () {
    // Given, when, then
    for (final date in [
      '2026-02-31T00:00:00',
      '2026-12-04T24:00:00',
      '2026-12-04 00:30:00',
      '2026-12-04',
      '2026-12-4T00:30:00',
      '',
    ]) {
      expect(
        () => calendarDateFromDateTime(date),
        throwsA(isA<InvalidCalendarDateException>()),
      );
    }
  });

  test('Given a date that is not a real YYYY-MM-DD day, when the period is resolved, then InvalidCalendarDateException is thrown', () {
    // Given, when, then
    for (final date in [
      '2026-02-31',
      '2026-02-29',
      '2026-13-01',
      '2026-12-7',
      '2026-12-04T00:30:00',
      '',
    ]) {
      expect(
        () =>
            calendarPeriodContaining(date: date, period: JournalingPeriod.day),
        throwsA(isA<InvalidCalendarDateException>()),
      );
    }
  });

  test('Given an invalid calendar date exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const InvalidCalendarDateException().toString(),
      'Invalid calendar date.',
    );
  });

  test('Given a day goal started today with an entry that morning, when periods are judged, then the current day is met', () {
    // Given
    final entryDate = calendarDateFromDateTime('2026-12-07T00:30:00');

    // When
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7, 23, 30),
      entryDates: [entryDate],
    );

    // Then
    expect(judgment.periods, hasLength(1));
    expect(judgment.periods.single.startDate, '2026-12-07');
    expect(judgment.periods.single.endDate, '2026-12-07');
    expect(judgment.periods.single.entryCount, 1);
    expect(judgment.periods.single.verdict, PeriodVerdict.met);
    expect(judgment.periods.single.current, isTrue);
  });

  test('Given a day goal started today and only a date before the start, when periods are judged, then the current day is in progress with no count', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7, 23, 30),
      entryDates: ['2026-12-06'],
    );

    // Then
    expect(judgment.periods, hasLength(1));
    expect(judgment.periods.single.entryCount, 0);
    expect(judgment.periods.single.verdict, PeriodVerdict.inProgress);
    expect(judgment.periods.single.current, isTrue);
  });

  test('Given two entries on the start date, one private and one public, when periods are judged, then both dates count', () {
    // Given — privacy is not an input; two dates still count as two.
    const entryDates = ['2026-12-07', '2026-12-07'];

    // When
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 7, 23, 30),
      entryDates: entryDates,
    );

    // Then
    expect(judgment.periods.single.entryCount, 2);
    expect(judgment.periods.single.verdict, PeriodVerdict.met);
  });

  test('Given a week goal started mid-week, when a pre-start date and the start date are judged, then only the start date counts and the week is met', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.week,
      startDate: '2026-12-04',
      now: DateTime(2026, 12, 5, 12),
      entryDates: ['2026-12-03', '2026-12-04'],
    );

    // Then
    expect(judgment.periods, hasLength(1));
    expect(judgment.periods.single.startDate, '2026-11-29');
    expect(judgment.periods.single.endDate, '2026-12-05');
    expect(judgment.periods.single.entryCount, 1);
    expect(judgment.periods.single.verdict, PeriodVerdict.met);
    expect(judgment.periods.single.current, isTrue);
  });

  test('Given a week goal started mid-week with no entries after the start, when the next week begins, then the first week is partial and the current week is in progress', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.week,
      startDate: '2026-12-04',
      now: DateTime(2026, 12, 6, 12),
      entryDates: const [],
    );

    // Then
    expect(judgment.periods, hasLength(2));
    expect(judgment.periods[0].startDate, '2026-11-29');
    expect(judgment.periods[0].endDate, '2026-12-05');
    expect(judgment.periods[0].entryCount, 0);
    expect(judgment.periods[0].verdict, PeriodVerdict.partial);
    expect(judgment.periods[0].current, isFalse);
    expect(judgment.periods[1].startDate, '2026-12-06');
    expect(judgment.periods[1].endDate, '2026-12-12');
    expect(judgment.periods[1].entryCount, 0);
    expect(judgment.periods[1].verdict, PeriodVerdict.inProgress);
    expect(judgment.periods[1].current, isTrue);
  });

  test('Given a week goal started mid-week that was met, when the next week begins with no entries, then the first week is met and the current week is in progress', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.week,
      startDate: '2026-12-04',
      now: DateTime(2026, 12, 6, 12),
      entryDates: ['2026-12-04'],
    );

    // Then
    expect(judgment.periods[0].verdict, PeriodVerdict.met);
    expect(judgment.periods[0].current, isFalse);
    expect(judgment.periods[1].verdict, PeriodVerdict.inProgress);
    expect(judgment.periods[1].current, isTrue);
  });

  test('Given a day goal with no entry on the start day, when the next day is judged, then the start day is missed and today is in progress', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-06',
      now: DateTime(2026, 12, 7, 12),
      entryDates: const [],
    );

    // Then
    expect(judgment.periods, hasLength(2));
    expect(judgment.periods[0].startDate, '2026-12-06');
    expect(judgment.periods[0].verdict, PeriodVerdict.missed);
    expect(judgment.periods[0].current, isFalse);
    expect(judgment.periods[1].startDate, '2026-12-07');
    expect(judgment.periods[1].verdict, PeriodVerdict.inProgress);
    expect(judgment.periods[1].current, isTrue);
  });

  test('Given a month goal started mid-month with count 2, when only one counting date exists, then the current month is in progress', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 2,
      period: JournalingPeriod.month,
      startDate: '2026-12-09',
      now: DateTime(2026, 12, 9, 12),
      entryDates: ['2026-12-01', '2026-12-09'],
    );

    // Then
    expect(judgment.periods, hasLength(1));
    expect(judgment.periods.single.entryCount, 1);
    expect(judgment.periods.single.verdict, PeriodVerdict.inProgress);
    expect(judgment.periods.single.current, isTrue);
  });

  test('Given four copies of one date and count 4, when the week is judged, then the entry count is 4 and the verdict is met', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 4,
      period: JournalingPeriod.week,
      startDate: '2026-12-04',
      now: DateTime(2026, 12, 5, 12),
      entryDates: ['2026-12-04', '2026-12-04', '2026-12-04', '2026-12-04'],
    );

    // Then
    expect(judgment.periods.single.entryCount, 4);
    expect(judgment.periods.single.verdict, PeriodVerdict.met);
  });

  test('Given a start date after today, when periods are judged, then the period list is empty', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-10',
      now: DateTime(2026, 12, 9, 12),
      entryDates: const [],
    );

    // Then
    expect(judgment.periods, isEmpty);
  });

  test('Given two met days, when the later date is replaced with a second copy of the earlier date, then the earlier day stays met and the later day becomes in progress', () {
    // Given
    final withBothDays = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 8, 15),
      entryDates: ['2026-12-07', '2026-12-08'],
    );

    // Then
    expect(withBothDays.periods, hasLength(2));
    expect(withBothDays.periods[0].verdict, PeriodVerdict.met);
    expect(withBothDays.periods[0].current, isFalse);
    expect(withBothDays.periods[1].verdict, PeriodVerdict.met);
    expect(withBothDays.periods[1].current, isTrue);

    // When — recalculate with the date list changed
    final afterChange = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 8, 15),
      entryDates: ['2026-12-07', '2026-12-07'],
    );

    // Then
    expect(afterChange.periods[0].entryCount, 2);
    expect(afterChange.periods[0].verdict, PeriodVerdict.met);
    expect(afterChange.periods[1].entryCount, 0);
    expect(afterChange.periods[1].verdict, PeriodVerdict.inProgress);
    expect(afterChange.periods[1].current, isTrue);
  });

  test('Given three consecutive met days, when periods are judged, then current and longest streaks are 3', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 9, 10),
      entryDates: ['2026-12-07', '2026-12-08', '2026-12-09'],
    );

    // Then
    expect(judgment.periods, hasLength(3));
    expect(
      judgment.periods.every((p) => p.verdict == PeriodVerdict.met),
      isTrue,
    );
    expect(judgment.periods[2].current, isTrue);
    expect(judgment.currentStreak, 3);
    expect(judgment.longestStreak, 3);
  });

  test('Given two met days and a current day with no entry, when periods are judged, then both streaks are 2', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 9, 10),
      entryDates: ['2026-12-07', '2026-12-08'],
    );

    // Then
    expect(judgment.periods[2].verdict, PeriodVerdict.inProgress);
    expect(judgment.periods[2].current, isTrue);
    expect(judgment.currentStreak, 2);
    expect(judgment.longestStreak, 2);
  });

  test('Given three met days, a missed day, and a later met day, when periods are judged, then current streak is 1 and longest is 3', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 11, 10),
      entryDates: ['2026-12-07', '2026-12-08', '2026-12-09', '2026-12-11'],
    );

    // Then
    expect(judgment.periods[3].startDate, '2026-12-10');
    expect(judgment.periods[3].verdict, PeriodVerdict.missed);
    expect(judgment.periods[4].verdict, PeriodVerdict.met);
    expect(judgment.currentStreak, 1);
    expect(judgment.longestStreak, 3);
  });

  test('Given a partial first week and a met current week, when periods are judged, then both streaks are 1', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 2,
      period: JournalingPeriod.week,
      startDate: '2026-12-04',
      now: DateTime(2026, 12, 6, 12),
      entryDates: ['2026-12-04', '2026-12-06', '2026-12-06'],
    );

    // Then
    expect(judgment.periods[0].verdict, PeriodVerdict.partial);
    expect(judgment.periods[0].entryCount, 1);
    expect(judgment.periods[1].verdict, PeriodVerdict.met);
    expect(judgment.periods[1].entryCount, 2);
    expect(judgment.currentStreak, 1);
    expect(judgment.longestStreak, 1);
  });

  test('Given a day goal with an entry after today, when periods are judged, then that later date adds no period', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 8, 12),
      entryDates: ['2026-12-07', '2026-12-15'],
    );

    // Then
    expect(judgment.periods, hasLength(2));
    expect(judgment.periods[0].startDate, '2026-12-07');
    expect(judgment.periods[0].verdict, PeriodVerdict.met);
    expect(judgment.periods[1].startDate, '2026-12-08');
    expect(judgment.periods[1].entryCount, 0);
    expect(judgment.periods[1].verdict, PeriodVerdict.inProgress);
    expect(judgment.periods[1].current, isTrue);
  });

  test('Given an interrupted day with an entry between met days, when periods are judged, then the streak skips the interruption', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 10, 10),
      entryDates: ['2026-12-07', '2026-12-08', '2026-12-09', '2026-12-10'],
      interruptedPeriodStarts: {'2026-12-09'},
    );

    // Then
    expect(judgment.periods[2].startDate, '2026-12-09');
    expect(judgment.periods[2].entryCount, 1);
    expect(judgment.periods[2].verdict, PeriodVerdict.interrupted);
    expect(judgment.currentStreak, 3);
    expect(judgment.longestStreak, 3);
  });

  test('Given an interrupted current day with an entry, when periods are judged, then today stays interrupted and the streak holds the prior met day', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-09',
      now: DateTime(2026, 12, 10, 10),
      entryDates: ['2026-12-09', '2026-12-10'],
      interruptedPeriodStarts: {'2026-12-10'},
    );

    // Then
    expect(judgment.periods, hasLength(2));
    expect(judgment.periods[0].verdict, PeriodVerdict.met);
    expect(judgment.periods[1].startDate, '2026-12-10');
    expect(judgment.periods[1].entryCount, 1);
    expect(judgment.periods[1].verdict, PeriodVerdict.interrupted);
    expect(judgment.periods[1].current, isTrue);
    expect(judgment.currentStreak, 1);
    expect(judgment.longestStreak, 1);
  });

  test('Given an interrupted set that also names a date that is not a period start, when periods are judged, then verdicts and streaks are unchanged', () {
    // Given
    const interrupted = {'2026-12-09', '2026-12-01'};

    // When
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-07',
      now: DateTime(2026, 12, 10, 10),
      entryDates: ['2026-12-07', '2026-12-08', '2026-12-09', '2026-12-10'],
      interruptedPeriodStarts: interrupted,
    );

    // Then
    expect(judgment.periods[2].verdict, PeriodVerdict.interrupted);
    expect(judgment.periods[2].entryCount, 1);
    expect(judgment.currentStreak, 3);
    expect(judgment.longestStreak, 3);
  });

  test('Given a start date after today, when periods are judged, then both streaks are 0', () {
    // Given, when
    final judgment = judgeCalendarPeriods(
      count: 1,
      period: JournalingPeriod.day,
      startDate: '2026-12-10',
      now: DateTime(2026, 12, 9, 12),
      entryDates: const [],
    );

    // Then
    expect(judgment.periods, isEmpty);
    expect(judgment.currentStreak, 0);
    expect(judgment.longestStreak, 0);
  });

  test('Given a count below 1, when periods are judged, then InvalidJournalingGoalException is thrown', () {
    // Given, when, then
    expect(
      () => judgeCalendarPeriods(
        count: 0,
        period: JournalingPeriod.day,
        startDate: '2026-12-07',
        now: DateTime(2026, 12, 8, 12),
        entryDates: const [],
      ),
      throwsA(isA<InvalidJournalingGoalException>()),
    );
  });

  test('Given an unpadded, impossible, or datetime string, when periods are judged, then InvalidCalendarDateException is thrown', () {
    // Given, when, then
    expect(
      () => judgeCalendarPeriods(
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2026-12-7',
        now: DateTime(2026, 12, 9, 12),
        entryDates: ['2026-12-07'],
      ),
      throwsA(isA<InvalidCalendarDateException>()),
    );
    expect(
      () => judgeCalendarPeriods(
        count: 1,
        period: JournalingPeriod.day,
        startDate: '2027-02-31',
        now: DateTime(2026, 12, 9, 12),
        entryDates: const [],
      ),
      throwsA(isA<InvalidCalendarDateException>()),
    );
    expect(
      () => judgeCalendarPeriods(
        count: 1,
        period: JournalingPeriod.month,
        startDate: '2026-12-01',
        now: DateTime(2026, 12, 9, 12),
        entryDates: ['2026-12-04T00:30:00'],
      ),
      throwsA(isA<InvalidCalendarDateException>()),
    );
  });
}
