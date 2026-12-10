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
}
