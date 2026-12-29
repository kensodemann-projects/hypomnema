import 'package:hypomnema/app/app_services.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_goal_repository.dart';
import 'fake_journal_entry_repository.dart';
import 'fake_prompt_repository.dart';
import 'unused_auth_service.dart';

class TestAppServices extends StatelessWidget {
  const TestAppServices({
    this.authService,
    this.journalEntries,
    this.prompts,
    this.goals,
    required this.child,
    super.key,
  });

  final AuthService? authService;
  final JournalEntryRepository? journalEntries;
  final PromptRepository? prompts;
  final GoalRepository? goals;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AppServices(
      authService: authService ?? const UnusedAuthService(),
      journalEntries: journalEntries ?? FakeJournalEntryRepository(),
      prompts: prompts ?? FakePromptRepository(),
      goals: goals ?? FakeGoalRepository(),
      child: child,
    );
  }
}
