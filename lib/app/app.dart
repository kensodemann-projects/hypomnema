import 'package:hypomnema/app/shell.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/auth/ui/login_screen.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:material_ui/material_ui.dart';

class MainApp extends StatelessWidget {
  const MainApp({
    required this.authService,
    required this.journalEntries,
    required this.prompts,
    required this.goals,
    required this.versionLabel,
    super.key,
  });

  final AuthService authService;
  final JournalEntryRepository journalEntries;
  final PromptRepository prompts;
  final GoalRepository goals;
  final String versionLabel;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      builder: (context, child) {
        return ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(child: child ?? const SizedBox.shrink()),
        );
      },
      home: _AuthGate(
        authService: authService,
        journalEntries: journalEntries,
        prompts: prompts,
        goals: goals,
        versionLabel: versionLabel,
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({
    required this.authService,
    required this.journalEntries,
    required this.prompts,
    required this.goals,
    required this.versionLabel,
  });

  final AuthService authService;
  final JournalEntryRepository journalEntries;
  final PromptRepository prompts;
  final GoalRepository goals;
  final String versionLabel;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: authService.signedIn,
      builder: (context, snapshot) {
        final signedIn = snapshot.data;
        if (signedIn == null) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(key: Key('auth-gate-progress')),
            ),
          );
        }
        if (signedIn) {
          return _SignedInShell(
            authService: authService,
            journalEntries: journalEntries,
            prompts: prompts,
            goals: goals,
          );
        }
        return LoginScreen(
          authService: authService,
          versionLabel: versionLabel,
        );
      },
    );
  }
}

class _SignedInShell extends StatefulWidget {
  const _SignedInShell({
    required this.authService,
    required this.journalEntries,
    required this.prompts,
    required this.goals,
  });

  final AuthService authService;
  final JournalEntryRepository journalEntries;
  final PromptRepository prompts;
  final GoalRepository goals;

  @override
  State<_SignedInShell> createState() => _SignedInShellState();
}

class _SignedInShellState extends State<_SignedInShell> {
  JournalingGoal? _goal;
  var _goalFailed = false;

  @override
  void initState() {
    super.initState();
    _ensureJournalingGoal();
  }

  Future<void> _ensureJournalingGoal() async {
    try {
      final goal = await widget.goals.ensureJournalingGoal();
      if (!mounted) {
        return;
      }
      setState(() {
        _goal = goal;
        _goalFailed = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _goal = null;
        _goalFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Shell(
      authService: widget.authService,
      journalEntries: widget.journalEntries,
      prompts: widget.prompts,
      goal: _goal,
      goalFailed: _goalFailed,
      goals: widget.goals,
      onGoalChanged: (goal) {
        setState(() {
          _goal = goal;
          _goalFailed = false;
        });
      },
    );
  }
}
