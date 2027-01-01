import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

void main() {
  test('Given entered local 2026-12-07 21:15 and clock 2026-12-08 09:00, when an entry is created, then localDateTime and UTC createdAt match', () {
    // Given
    final entered = DateTime(2026, 12, 7, 21, 15);
    final clock = DateTime(2026, 12, 8, 9);

    // When
    final entry = TrackingEntry.create(
      id: 'entry-1',
      localDateTime: entered,
      now: clock,
    );

    // Then
    expect(entry.localDateTime, '2026-12-07T21:15:00');
    expect(entry.createdAt, clock.toUtc());
    expect(entry.createdAt.isUtc, isTrue);
  });

  test('Given a memo with surrounding whitespace, when an entry is created, then the trimmed memo is stored', () {
    final entry = TrackingEntry.create(
      id: 'entry-1',
      localDateTime: DateTime(2026, 12, 7, 21, 15),
      memo: '  felt good  ',
      now: DateTime(2026, 12, 8, 9),
    );

    expect(entry.memo, 'felt good');
  });

  test('Given a blank memo, when an entry is created, then memo is absent', () {
    final entry = TrackingEntry.create(
      id: 'entry-1',
      localDateTime: DateTime(2026, 12, 7, 21, 15),
      memo: '   ',
      now: DateTime(2026, 12, 8, 9),
    );

    expect(entry.memo, isNull);
  });

  test(
    'Given stored fields, when an entry is restored, then values are kept',
    () {
      final createdAt = DateTime.utc(2026, 12, 8, 15);

      final entry = TrackingEntry.restore(
        id: 'entry-1',
        localDateTime: '2026-12-07T21:15:00',
        memo: 'note',
        createdAt: createdAt,
      );

      expect(entry.id, 'entry-1');
      expect(entry.localDateTime, '2026-12-07T21:15:00');
      expect(entry.memo, 'note');
      expect(entry.createdAt, createdAt);
    },
  );

  test('Given an entry, when it is revised, then localDateTime and memo change and id and createdAt stay', () {
    final entry = TrackingEntry.create(
      id: 'entry-1',
      localDateTime: DateTime(2026, 12, 7, 21, 15),
      memo: 'first',
      now: DateTime(2026, 12, 8, 9),
    );

    final revised = entry.revise(
      localDateTime: DateTime(2026, 12, 6, 18, 30),
      memo: '  updated  ',
    );

    expect(revised.id, entry.id);
    expect(revised.localDateTime, '2026-12-06T18:30:00');
    expect(revised.memo, 'updated');
    expect(revised.createdAt, entry.createdAt);
  });

  test('Given an empty id, when an entry is created, then InvalidTrackingEntryException is thrown', () {
    expect(
      () => TrackingEntry.create(
        id: '',
        localDateTime: DateTime(2026, 12, 7, 21, 15),
        now: DateTime(2026, 12, 8, 9),
      ),
      throwsA(isA<InvalidTrackingEntryException>()),
    );
  });

  test('Given a memo with a newline, when an entry is created, then InvalidTrackingEntryException is thrown', () {
    expect(
      () => TrackingEntry.create(
        id: 'entry-1',
        localDateTime: DateTime(2026, 12, 7, 21, 15),
        memo: 'line one\nline two',
        now: DateTime(2026, 12, 8, 9),
      ),
      throwsA(isA<InvalidTrackingEntryException>()),
    );
  });

  test('Given a spring-forward gap wall clock 2027-03-14T02:30:00, when an entry is restored, then it is accepted', () {
    final entry = TrackingEntry.restore(
      id: 'entry-1',
      localDateTime: '2027-03-14T02:30:00',
      createdAt: DateTime.utc(2027, 3, 14, 12),
    );

    expect(entry.localDateTime, '2027-03-14T02:30:00');
  });

  test('Given an impossible localDateTime string, when an entry is restored, then InvalidTrackingEntryException is thrown', () {
    expect(
      () => TrackingEntry.restore(
        id: 'entry-1',
        localDateTime: '2026-02-31T12:00:00',
        createdAt: DateTime.utc(2026, 12, 8),
      ),
      throwsA(isA<InvalidTrackingEntryException>()),
    );
  });

  test('Given an invalid tracking entry exception, when it is converted to a string, then the string names that failure', () {
    expect(
      const InvalidTrackingEntryException().toString(),
      'Invalid tracking entry.',
    );
  });
}
