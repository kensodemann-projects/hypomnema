import 'package:hypomnema/app/app_services.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/data/tracking_entry_repository.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_goal_repository.dart';
import 'fake_journal_entry_repository.dart';
import 'fake_prompt_repository.dart';
import 'fake_tracking_entry_repository.dart';
import 'unused_auth_service.dart';

class TestAppServices extends StatefulWidget {
  const TestAppServices({
    this.authService,
    this.journalEntries,
    this.prompts,
    this.goals,
    this.trackingEntries,
    required this.child,
    super.key,
  });

  final AuthService? authService;
  final JournalEntryRepository? journalEntries;
  final PromptRepository? prompts;
  final GoalRepository? goals;
  final TrackingEntryRepository? trackingEntries;
  final Widget child;

  @override
  State<TestAppServices> createState() => _TestAppServicesState();
}

class _TestAppServicesState extends State<TestAppServices> {
  late final JournalEntryRepository _journalEntries =
      widget.journalEntries ?? FakeJournalEntryRepository();
  late final PromptRepository _prompts =
      widget.prompts ?? FakePromptRepository();
  late final GoalRepository _goals = widget.goals ?? FakeGoalRepository();
  late final TrackingEntryRepository _trackingEntries =
      widget.trackingEntries ?? FakeTrackingEntryRepository();

  @override
  Widget build(BuildContext context) {
    return AppServices(
      authService: widget.authService ?? const UnusedAuthService(),
      journalEntries: widget.journalEntries ?? _journalEntries,
      prompts: widget.prompts ?? _prompts,
      goals: widget.goals ?? _goals,
      trackingEntries: widget.trackingEntries ?? _trackingEntries,
      child: widget.child,
    );
  }
}
