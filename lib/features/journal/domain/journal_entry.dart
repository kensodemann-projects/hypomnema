import 'package:hypomnema/core/utils/calendar_date.dart';

class InvalidJournalEntryException implements Exception {
  const InvalidJournalEntryException();

  @override
  String toString() => 'Invalid journal entry.';
}

class JournalEntry {
  const JournalEntry._({
    required this.id,
    required this.subject,
    required this.mood,
    required this.text,
    required this.private,
    required this.localDateTime,
    required this.createdAt,
  });

  final String id;
  final String subject;
  final int mood;
  final String text;
  final bool private;
  final String localDateTime;
  final DateTime createdAt;

  static JournalEntry create({
    required String id,
    required String subject,
    required int mood,
    required String text,
    required bool private,
    required DateTime now,
  }) {
    final trimmedSubject = subject.trim();
    final trimmedText = text.trim();
    if (id.isEmpty ||
        trimmedSubject.isEmpty ||
        !_isMood(mood) ||
        trimmedText.isEmpty) {
      throw const InvalidJournalEntryException();
    }
    return JournalEntry._(
      id: id,
      subject: trimmedSubject,
      mood: mood,
      text: trimmedText,
      private: private,
      localDateTime: formatStoredLocalDateTime(now.toLocal()),
      createdAt: now.toUtc(),
    );
  }

  static JournalEntry restore({
    required String id,
    required String subject,
    required int mood,
    required String text,
    required bool private,
    required String localDateTime,
    required DateTime createdAt,
  }) {
    final trimmedSubject = subject.trim();
    final trimmedText = text.trim();
    if (id.isEmpty ||
        trimmedSubject.isEmpty ||
        !_isMood(mood) ||
        trimmedText.isEmpty ||
        !isStoredLocalDateTime(localDateTime)) {
      throw const InvalidJournalEntryException();
    }
    return JournalEntry._(
      id: id,
      subject: trimmedSubject,
      mood: mood,
      text: trimmedText,
      private: private,
      localDateTime: localDateTime,
      createdAt: createdAt.toUtc(),
    );
  }

  JournalEntry revise({
    required String subject,
    required int mood,
    required String text,
    required bool private,
  }) {
    final trimmedSubject = subject.trim();
    final trimmedText = text.trim();
    if (trimmedSubject.isEmpty || !_isMood(mood) || trimmedText.isEmpty) {
      throw const InvalidJournalEntryException();
    }
    return JournalEntry._(
      id: id,
      subject: trimmedSubject,
      mood: mood,
      text: trimmedText,
      private: private,
      localDateTime: localDateTime,
      createdAt: createdAt,
    );
  }
}

bool _isMood(int mood) => mood >= 1 && mood <= 5;
