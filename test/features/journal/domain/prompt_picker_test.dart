import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/journal/domain/prompt_picker.dart';

void main() {
  test('Given prompts and no current prompt, when a choice is made, then nextIndex receives the eligible length and selects that prompt', () {
    // Given
    const prompts = ['', 'one', '   ', 'two', 'three'];
    int? received;

    // When
    final choice = choosePrompt(
      prompts: prompts,
      current: null,
      nextIndex: (exclusiveMax) {
        received = exclusiveMax;
        return 1;
      },
    );

    // Then
    expect(received, 3);
    expect(choice, 'two');
  });

  test('Given a current prompt, when a choice is made, then nextIndex receives the count of the other prompts and the result is never the current text', () {
    // Given
    const prompts = ['one', '  ', 'two', 'one', 'three', 'two'];
    const indexes = [0, 1, 2];

    // When
    final choices = [
      for (final index in indexes)
        choosePrompt(
          prompts: prompts,
          current: 'one',
          nextIndex: (exclusiveMax) {
            expect(exclusiveMax, 3);
            return index;
          },
        ),
    ];

    // Then
    expect(choices, ['two', 'three', 'two']);
    expect(choices, isNot(contains('one')));
  });

  test('Given an empty list, a list of blanks, or only the current prompt, when a choice is made, then the choice is empty', () {
    // Given
    int unused(int exclusiveMax) {
      fail('nextIndex was called with $exclusiveMax');
    }

    // When
    final empty = choosePrompt(
      prompts: const [],
      current: null,
      nextIndex: unused,
    );
    final blanks = choosePrompt(
      prompts: const ['', '   '],
      current: null,
      nextIndex: unused,
    );
    final onlyCurrent = choosePrompt(
      prompts: const ['only', 'only', '   '],
      current: 'only',
      nextIndex: unused,
    );

    // Then
    expect(empty, isNull);
    expect(blanks, isNull);
    expect(onlyCurrent, isNull);
  });
}
