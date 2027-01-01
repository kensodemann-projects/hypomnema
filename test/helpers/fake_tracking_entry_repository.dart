import 'dart:async';

import 'package:hypomnema/features/goals/data/tracking_entry_repository.dart';
import 'package:hypomnema/features/goals/domain/tracking_entry.dart';

class FakeTrackingEntryRepository implements TrackingEntryRepository {
  FakeTrackingEntryRepository({DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime(2026, 12, 7, 12));

  final DateTime Function() _clock;
  final _stored = <String, List<TrackingEntry>>{};
  final _updates = <String, StreamController<List<TrackingEntry>>>{};
  var _nextId = 0;

  @override
  Future<TrackingEntry> save({
    required String goalId,
    required DateTime localDateTime,
    String? memo,
  }) async {
    _nextId += 1;
    final entry = TrackingEntry.create(
      id: 'entry-$_nextId',
      localDateTime: localDateTime,
      memo: memo,
      now: _clock(),
    );
    final entries = _stored.putIfAbsent(goalId, () => <TrackingEntry>[]);
    entries.add(entry);
    entries.sort(_newestFirst);
    _publish(goalId);
    return entry;
  }

  @override
  Future<TrackingEntry> read({
    required String goalId,
    required String entryId,
  }) async {
    for (final entry in _stored[goalId] ?? const <TrackingEntry>[]) {
      if (entry.id == entryId) {
        return entry;
      }
    }
    throw const InvalidTrackingEntryException();
  }

  @override
  Stream<List<TrackingEntry>> watch({required String goalId}) async* {
    yield List<TrackingEntry>.unmodifiable(_stored[goalId] ?? const []);
    yield* _controller(goalId).stream;
  }

  @override
  Future<TrackingEntry> update({
    required String goalId,
    required TrackingEntry entry,
    required DateTime localDateTime,
    String? memo,
  }) async {
    final entries = _stored[goalId];
    if (entries == null) {
      throw const InvalidTrackingEntryException();
    }
    final index = entries.indexWhere((stored) => stored.id == entry.id);
    if (index < 0) {
      throw const InvalidTrackingEntryException();
    }
    final revised = entry.revise(localDateTime: localDateTime, memo: memo);
    entries[index] = revised;
    entries.sort(_newestFirst);
    _publish(goalId);
    return revised;
  }

  @override
  Future<void> delete({required String goalId, required String entryId}) async {
    final entries = _stored[goalId];
    if (entries == null) {
      return;
    }
    entries.removeWhere((entry) => entry.id == entryId);
    _publish(goalId);
  }

  StreamController<List<TrackingEntry>> _controller(String goalId) {
    return _updates.putIfAbsent(
      goalId,
      StreamController<List<TrackingEntry>>.broadcast,
    );
  }

  void _publish(String goalId) {
    final controller = _updates[goalId];
    if (controller != null && controller.hasListener) {
      controller.add(
        List<TrackingEntry>.unmodifiable(_stored[goalId] ?? const []),
      );
    }
  }

  int _newestFirst(TrackingEntry left, TrackingEntry right) {
    final compared = right.localDateTime.compareTo(left.localDateTime);
    if (compared != 0) {
      return compared;
    }
    return right.createdAt.compareTo(left.createdAt);
  }
}
