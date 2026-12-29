import 'package:hypomnema/app/shell.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/auth/ui/login_screen.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MainApp extends StatelessWidget {
  const MainApp({required this.versionLabel, super.key});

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
      home: _AuthGate(versionLabel: versionLabel),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate({required this.versionLabel});

  final String versionLabel;

  @override
  Widget build(BuildContext context) {
    final authService = context.read<AuthService>();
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
          return const _SignedInShell();
        }
        return LoginScreen(versionLabel: versionLabel);
      },
    );
  }
}

class _SignedInShell extends StatefulWidget {
  const _SignedInShell();

  @override
  State<_SignedInShell> createState() => _SignedInShellState();
}

class _SignedInShellState extends State<_SignedInShell> {
  JournalingGoal? _goal;
  var _goalFailed = false;
  var _ensureStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_ensureStarted) {
      return;
    }
    _ensureStarted = true;
    _ensureJournalingGoal();
  }

  Future<void> _ensureJournalingGoal() async {
    final goals = context.read<GoalRepository>();
    try {
      final goal = await goals.ensureJournalingGoal();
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
      authService: context.read<AuthService>(),
      journalEntries: context.read<JournalEntryRepository>(),
      prompts: context.read<PromptRepository>(),
      goal: _goal,
      goalFailed: _goalFailed,
      goals: context.read<GoalRepository>(),
      onGoalChanged: (goal) {
        setState(() {
          _goal = goal;
          _goalFailed = false;
        });
      },
    );
  }
}
