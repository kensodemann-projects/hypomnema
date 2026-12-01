import 'package:cloud_firestore/cloud_firestore.dart';

abstract interface class PromptRepository {
  Future<List<String>> load();
}

class FirestorePromptRepository implements PromptRepository {
  FirestorePromptRepository({required this._firestore});

  final FirebaseFirestore _firestore;

  @override
  Future<List<String>> load() async {
    final snapshot = await _firestore.collection('prompts').get();
    final docs = [...snapshot.docs]..sort((a, b) => a.id.compareTo(b.id));
    final prompts = <String>[];
    for (final doc in docs) {
      final text = doc.data()['text'];
      if (text is! String) {
        continue;
      }
      final trimmed = text.trim();
      if (trimmed.isEmpty) {
        continue;
      }
      prompts.add(trimmed);
    }
    return prompts;
  }
}
