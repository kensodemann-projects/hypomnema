import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _contractPrompts = [
  "What's something you're looking forward to this week, and why does it matter to you?",
  'Describe a small moment from today that you want to remember.',
  'What is taking up the most space in your head right now?',
  'Who made your day better recently? What did they do?',
  'What would you tell yourself from one year ago?',
  "What's one thing you've been avoiding, and what's the smallest step toward it?",
];

void main() {
  test('Given the starting prompt list, when it is read, then it holds at least 100 ordered unique prompts including the contract six', () {
    // Given
    final file = File('prompts/starting-prompts.json');

    // When
    final decoded = jsonDecode(file.readAsStringSync());

    // Then
    expect(decoded, isA<List<dynamic>>());
    final prompts = decoded as List<dynamic>;
    expect(prompts.length, greaterThanOrEqualTo(100));

    final idPattern = RegExp(r'^prompt-\d{3,}$');
    final ids = <String>[];
    final texts = <String>[];
    for (final prompt in prompts) {
      expect(prompt, isA<Map<String, dynamic>>());
      final map = prompt as Map<String, dynamic>;
      final id = map['id'];
      final text = map['text'];
      expect(id, isA<String>());
      expect(text, isA<String>());
      final promptId = id as String;
      final promptText = text as String;
      expect(idPattern.hasMatch(promptId), isTrue, reason: promptId);
      final trimmed = promptText.trim();
      expect(trimmed, isNotEmpty);
      ids.add(promptId);
      texts.add(trimmed);
    }

    expect(ids.toSet(), hasLength(ids.length));
    expect(texts.toSet(), hasLength(texts.length));
    expect(ids, [...ids]..sort());
    expect(ids.first, 'prompt-001');
    expect(texts.toSet(), containsAll(_contractPrompts));
  });
}
