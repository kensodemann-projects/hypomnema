import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';

void main() {
  test('Given prompt documents with text, when they are loaded, then the trimmed text is returned in document id order', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('prompts').doc('prompt-010').set({
      'text': '  ten  ',
    });
    await firestore.collection('prompts').doc('prompt-002').set({
      'text': 'two',
    });
    await firestore.collection('prompts').doc('prompt-001').set({
      'text': ' one ',
    });
    final repository = FirestorePromptRepository(firestore: firestore);

    // When
    final prompts = await repository.load();

    // Then
    expect(prompts, ['one', 'two', 'ten']);
  });

  test('Given a missing, non-string, or blank text field, when prompts are loaded, then those documents are omitted', () async {
    // Given
    final firestore = FakeFirebaseFirestore();
    await firestore.collection('prompts').doc('prompt-004').set({
      'text': 'kept',
    });
    await firestore.collection('prompts').doc('prompt-001').set({
      'other': 'missing',
    });
    await firestore.collection('prompts').doc('prompt-002').set({'text': 2});
    await firestore.collection('prompts').doc('prompt-003').set({
      'text': '   ',
    });
    final repository = FirestorePromptRepository(firestore: firestore);

    // When
    final prompts = await repository.load();

    // Then
    expect(prompts, ['kept']);
  });

  test('Given no prompt documents, when prompts are loaded, then the list is empty', () async {
    // Given
    final repository = FirestorePromptRepository(
      firestore: FakeFirebaseFirestore(),
    );

    // When
    final prompts = await repository.load();

    // Then
    expect(prompts, isEmpty);
  });
}
