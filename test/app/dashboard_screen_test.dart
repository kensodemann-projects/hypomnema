import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/app/dashboard_screen.dart';
import 'package:hypomnema/app/shell.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/ui/journal_editor.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../helpers/app_services.dart';
import '../helpers/fake_goal_repository.dart';
import '../helpers/fake_journal_entry_repository.dart';
import '../helpers/viewport.dart';

final _saturday = DateTime(2026, 11, 14, 12);
final _phone = Size(kDesktopLayoutMinWidth - 200, 800);
final _desktop = Size(kDesktopLayoutMinWidth + 150, 800);

JournalEntry _todayEntry({int mood = 4}) {
  return JournalEntry.restore(
    id: 'today',
    subject: 'Morning',
    mood: mood,
    text: 'Hello',
    private: false,
    localDateTime: '2026-11-14T08:02:00',
    createdAt: DateTime.utc(2026, 11, 14, 14, 2),
  );
}

Future<void> _pumpDashboard(
  WidgetTester tester, {
  required Size size,
  ThemeData? theme,
  JournalingGoal? goal,
  bool goalFailed = false,
  FakeJournalEntryRepository? repository,
  VoidCallback? onOpenJournal,
}) async {
  setLogicalViewportSize(tester, size);
  await tester.pumpWidget(
    TestAppServices(
      journalEntries: repository ?? FakeJournalEntryRepository(),
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: Scaffold(
          body: DashboardScreen(
            goal: goalFailed
                ? null
                : goal ?? JournalingGoal.create(now: _saturday),
            goalFailed: goalFailed,
            onOpenJournal: onOpenJournal ?? () {},
            clock: () => _saturday,
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Given the phone empty dashboard, when it builds, then the empty journaling panel matches the contract',
    (tester) async {
      await _pumpDashboard(tester, size: _phone);

      expect(find.byKey(const Key('dashboard-title')), findsOneWidget);
      expect(find.text('Dashboard'), findsOneWidget);
      expect(find.text('Sat, Nov 14 · Week of Nov 8–14'), findsOneWidget);
      expect(find.text('Journaling'), findsOneWidget);
      expect(find.text('Journal once per day'), findsOneWidget);
      expect(find.text('0 of 1'), findsOneWidget);
      expect(find.text('today'), findsOneWidget);
      expect(find.text('No entries yet'), findsOneWidget);
      expect(find.byKey(const Key('journaling-today')), findsNothing);
      expect(find.byKey(const Key('journaling-mood')), findsNothing);
      expect(find.text('Write'), findsOneWidget);
      expect(find.byIcon(Icons.edit), findsWidgets);
      expect(find.byIcon(Icons.edit_note), findsOneWidget);
      expect(find.text('Add Goal'), findsNothing);
      expect(find.text('No goals yet'), findsNothing);
    },
  );

  testWidgets(
    'Given the desktop empty dashboard, when it builds, then the empty journaling panel matches the contract',
    (tester) async {
      await _pumpDashboard(tester, size: _desktop);

      expect(
        find.text('Saturday, November 14 · Week of Nov 8–14'),
        findsOneWidget,
      );
      expect(find.text('Journal once per day'), findsOneWidget);
      expect(find.text('0 of 1'), findsOneWidget);
      expect(find.text('No entries yet'), findsOneWidget);
      expect(find.byKey(const Key('journaling-today')), findsNothing);
      expect(find.text('Add Goal'), findsNothing);
      expect(find.text('No goals yet'), findsNothing);
    },
  );

  testWidgets(
    'Given a replaced journal repository, when the dashboard rebuilds, then the panel follows the new instance',
    (tester) async {
      await _pumpDashboard(tester, size: _phone);
      expect(find.text('0 of 1'), findsOneWidget);

      await _pumpDashboard(
        tester,
        size: _phone,
        repository: FakeJournalEntryRepository(entries: [_todayEntry()]),
      );

      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.byKey(const Key('journaling-today')), findsOneWidget);
      expect(find.text('No entries yet'), findsNothing);
    },
  );

  testWidgets(
    'Given TestAppServices rebuilds with default fakes, when an entry is saved, then the dashboard watch still updates',
    (tester) async {
      late VoidCallback rebuildHarness;
      late JournalEntryRepository repositoryBefore;
      setLogicalViewportSize(tester, _phone);
      await tester.pumpWidget(
        StatefulBuilder(
          builder: (context, setState) {
            rebuildHarness = () => setState(() {});
            return TestAppServices(
              child: MaterialApp(
                theme: AppTheme.light,
                home: Scaffold(
                  body: DashboardScreen(
                    goal: JournalingGoal.create(now: _saturday),
                    goalFailed: false,
                    onOpenJournal: () {},
                    clock: () => _saturday,
                  ),
                ),
              ),
            );
          },
        ),
      );
      await tester.pumpAndSettle();
      repositoryBefore = tester
          .element(find.byType(DashboardScreen))
          .read<JournalEntryRepository>();
      expect(find.text('0 of 1'), findsOneWidget);

      rebuildHarness();
      await tester.pump();

      final repositoryAfter = tester
          .element(find.byType(DashboardScreen))
          .read<JournalEntryRepository>();
      expect(identical(repositoryBefore, repositoryAfter), isTrue);

      final journal = repositoryBefore as FakeJournalEntryRepository;
      await journal.save(
        subject: 'Morning',
        mood: 4,
        text: 'Hello',
        private: false,
      );
      await tester.pumpAndSettle();

      expect(journal.saves.length, 1);
      expect(find.text('No entries yet'), findsNothing);
    },
  );

  testWidgets(
    'Given a desktop width just above the layout min, when the panel builds, then it stays one column across the padded body',
    (tester) async {
      await _pumpDashboard(
        tester,
        size: const Size(kDesktopLayoutMinWidth + 40, 800),
      );

      final panelSize = tester.getSize(
        find.byKey(const Key('journaling-panel')),
      );
      expect(panelSize.width, kDesktopLayoutMinWidth + 40 - 56);
    },
  );

  testWidgets(
    'Given an entry dated today on the phone, when it builds, then Today and the mood appear on the progress row',
    (tester) async {
      await _pumpDashboard(
        tester,
        size: _phone,
        repository: FakeJournalEntryRepository(entries: [_todayEntry()]),
      );

      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.byKey(const Key('journaling-today')), findsOneWidget);
      expect(find.text('Today'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);
      expect(find.text('No entries yet'), findsNothing);
      expect(find.text('Latest mood'), findsNothing);
      final mood = tester.widget<MoodSwatch>(
        find.byKey(const Key('journaling-mood')),
      );
      expect(mood.mood, 4);
    },
  );

  testWidgets(
    'Given an entry dated today on desktop, when it builds, then Latest mood appears on the meta line',
    (tester) async {
      await _pumpDashboard(
        tester,
        size: _desktop,
        repository: FakeJournalEntryRepository(entries: [_todayEntry()]),
      );

      expect(find.text('1 of 1'), findsOneWidget);
      expect(find.byKey(const Key('journaling-today')), findsOneWidget);
      expect(find.text('Latest mood'), findsOneWidget);
      expect(find.text('No entries yet'), findsNothing);
      final mood = tester.widget<MoodSwatch>(
        find.byKey(const Key('journaling-mood')),
      );
      expect(mood.mood, 4);
    },
  );

  testWidgets(
    'Given the dark theme, when the empty panel builds, then the wash uses the dark primary container and surface',
    (tester) async {
      await _pumpDashboard(tester, size: _phone, theme: AppTheme.dark);

      final ink = tester.widget<Ink>(
        find.descendant(
          of: find.byKey(const Key('journaling-panel')),
          matching: find.byType(Ink),
        ),
      );
      final decoration = ink.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors[0], AppTheme.dark.colorScheme.primaryContainer);
      expect(gradient.colors[1], AppTheme.dark.colorScheme.surface);
      expect(gradient.colors[2], AppTheme.dark.colorScheme.surface);
    },
  );

  testWidgets(
    'Given the light theme, when the empty panel builds, then the wash uses the light primary container and surface',
    (tester) async {
      await _pumpDashboard(tester, size: _phone, theme: AppTheme.light);

      final ink = tester.widget<Ink>(
        find.descendant(
          of: find.byKey(const Key('journaling-panel')),
          matching: find.byType(Ink),
        ),
      );
      final decoration = ink.decoration! as BoxDecoration;
      final gradient = decoration.gradient! as LinearGradient;
      expect(gradient.colors[0], AppTheme.light.colorScheme.primaryContainer);
      expect(gradient.colors[1], AppTheme.light.colorScheme.surface);
    },
  );

  testWidgets(
    'Given the phone dashboard, when Write is tapped, then the editor opens and the journal is not opened',
    (tester) async {
      var openedJournal = false;
      await _pumpDashboard(
        tester,
        size: _phone,
        onOpenJournal: () => openedJournal = true,
      );

      await tester.tap(find.byKey(const Key('journaling-write')));
      await tester.pumpAndSettle();

      expect(find.byType(JournalEditor), findsOneWidget);
      expect(find.text('New entry'), findsOneWidget);
      expect(openedJournal, isFalse);
    },
  );

  testWidgets(
    'Given the journaling panel, when it builds, then Write is outside the summary tap target',
    (tester) async {
      await _pumpDashboard(tester, size: _phone);

      expect(
        find.ancestor(
          of: find.byKey(const Key('journaling-write')),
          matching: find.byWidgetPredicate(
            (widget) => widget is InkWell && widget.onTap != null,
          ),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Given the desktop dashboard, when Write is tapped, then the editor dialog opens and the journal is not opened',
    (tester) async {
      var openedJournal = false;
      await _pumpDashboard(
        tester,
        size: _desktop,
        onOpenJournal: () => openedJournal = true,
      );

      await tester.tap(find.byKey(const Key('journaling-write')));
      await tester.pumpAndSettle();

      expect(find.byType(JournalEditor), findsOneWidget);
      expect(find.text('New journal entry'), findsOneWidget);
      expect(openedJournal, isFalse);
    },
  );

  testWidgets(
    'Given the phone dashboard, when the panel is tapped outside Write, then the journal opens and the editor does not',
    (tester) async {
      var openedJournal = false;
      await _pumpDashboard(
        tester,
        size: _phone,
        onOpenJournal: () => openedJournal = true,
      );

      await tester.tap(find.text('Journal once per day'));
      await tester.pumpAndSettle();

      expect(openedJournal, isTrue);
      expect(find.byType(JournalEditor), findsNothing);
    },
  );

  testWidgets(
    'Given goalFailed, when the dashboard builds, then the failure snackbar is shown and the panel is absent',
    (tester) async {
      await _pumpDashboard(tester, size: _phone, goalFailed: true);

      expect(find.byKey(const Key('journaling-panel')), findsNothing);
      expect(
        find.text('The journaling goal could not be loaded.'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dashboard-loading')), findsNothing);
    },
  );

  testWidgets(
    'Given the entry watch fails, when the dashboard builds, then the failure snackbar is shown and the panel is absent',
    (tester) async {
      final repository = FakeJournalEntryRepository()
        ..watchError = Exception('boom');
      await _pumpDashboard(tester, size: _phone, repository: repository);

      expect(find.byKey(const Key('journaling-panel')), findsNothing);
      expect(find.text('The entries could not be loaded.'), findsOneWidget);
    },
  );

  testWidgets(
    'Given the entry watch has not emitted, when the dashboard builds, then the loading indicator is shown',
    (tester) async {
      final hold = Completer<void>();
      final repository = FakeJournalEntryRepository()..holdWatch = hold;
      setLogicalViewportSize(tester, _phone);
      await tester.pumpWidget(
        TestAppServices(
          journalEntries: repository,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: DashboardScreen(
                goal: JournalingGoal.create(now: _saturday),
                goalFailed: false,
                onOpenJournal: () {},
                clock: () => _saturday,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('dashboard-loading')), findsOneWidget);
      expect(find.byKey(const Key('journaling-panel')), findsNothing);

      hold.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journaling-panel')), findsOneWidget);
    },
  );

  testWidgets(
    'Given a saved journaling goal change, when Dashboard is shown, then the panel uses the new setting and count',
    (tester) async {
      var goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-01',
      );
      final goals = FakeGoalRepository(clock: () => _saturday)
        ..savedGoal = goal;
      final entries = FakeJournalEntryRepository(
        entries: [
          for (var day = 1; day <= 14; day++)
            JournalEntry.restore(
              id: 'nov-$day',
              subject: 'Day $day',
              mood: 3,
              text: 'Note',
              private: false,
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
              createdAt: DateTime.utc(2026, 11, day, 18),
            ),
        ],
      );
      setLogicalViewportSize(tester, _phone);
      await tester.pumpWidget(
        TestAppServices(
          journalEntries: entries,
          goals: goals,
          child: MaterialApp(
            theme: AppTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) {
                return Shell(
                  goal: goal,
                  goalFailed: false,
                  clock: () => _saturday,
                  onGoalChanged: (saved) => setState(() => goal = saved),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Journal'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-goal-save-change')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-goal-save-change')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();

      expect(find.text('Journal 20 times per month'), findsOneWidget);
      expect(find.text('14 of 20'), findsOneWidget);
      expect(find.text('this month'), findsOneWidget);
    },
  );
}
