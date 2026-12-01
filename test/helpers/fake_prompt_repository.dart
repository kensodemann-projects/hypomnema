import 'package:hypomnema/features/journal/data/prompt_repository.dart';

class FakePromptRepository implements PromptRepository {
  FakePromptRepository({List<String>? prompts, this.error})
    : prompts = prompts ?? const [];

  final List<String> prompts;
  Object? error;
  var loads = 0;

  @override
  Future<List<String>> load() async {
    loads += 1;
    final error = this.error;
    if (error != null) {
      throw error;
    }
    return prompts;
  }
}
