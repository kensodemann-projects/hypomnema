String? choosePrompt({
  required List<String> prompts,
  required String? current,
  required int Function(int exclusiveMax) nextIndex,
}) {
  final eligible = [
    for (final prompt in prompts)
      if (prompt.trim().isNotEmpty && prompt != current) prompt,
  ];
  if (eligible.isEmpty) {
    return null;
  }
  return eligible[nextIndex(eligible.length)];
}
