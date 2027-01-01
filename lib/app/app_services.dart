import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/data/tracking_entry_repository.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AppServices extends StatelessWidget {
  const AppServices({
    required this.authService,
    required this.journalEntries,
    required this.prompts,
    required this.goals,
    required this.trackingEntries,
    required this.child,
    super.key,
  });

  final AuthService authService;
  final JournalEntryRepository journalEntries;
  final PromptRepository prompts;
  final GoalRepository goals;
  final TrackingEntryRepository trackingEntries;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthService>.value(value: authService),
        Provider<JournalEntryRepository>.value(value: journalEntries),
        Provider<PromptRepository>.value(value: prompts),
        Provider<GoalRepository>.value(value: goals),
        Provider<TrackingEntryRepository>.value(value: trackingEntries),
      ],
      child: child,
    );
  }
}
