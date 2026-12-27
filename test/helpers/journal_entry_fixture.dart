import 'package:hypomnema/features/journal/domain/journal_entry.dart';

/// Builds a [JournalEntry] for widget and unit tests with the usual mood-trend
/// defaults.
JournalEntry journalEntryFixture({
  required String localDateTime,
  String? id,
  String subject = 'Note',
  int mood = 3,
  String text = 'hello',
  bool private = false,
  DateTime? createdAt,
}) {
  return JournalEntry.restore(
    id: id ?? localDateTime,
    subject: subject,
    mood: mood,
    text: text,
    private: private,
    localDateTime: localDateTime,
    createdAt: createdAt ?? DateTime.parse(localDateTime),
  );
}
