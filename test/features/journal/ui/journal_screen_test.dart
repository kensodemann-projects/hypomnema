import 'dart:async';
import 'dart:ui' show CheckedState, SemanticsAction, Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/domain/journal_list.dart';
import 'package:hypomnema/features/journal/ui/journal_entry_detail.dart';
import 'package:hypomnema/features/journal/ui/journal_screen.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/app_services.dart';
import '../../../helpers/fake_goal_repository.dart';
import '../../../helpers/fake_journal_entry_repository.dart';
import '../../../helpers/fake_prompt_repository.dart';
import '../../../helpers/viewport.dart';

const _saveFailed = 'The entry could not be saved.';
const _loadFailed = 'The entries could not be loaded.';
const _goalFailed = 'The journaling goal could not be loaded.';
const _emptyTitle = 'Start your journal';
const _emptyAction = 'Write your first entry';
const _emptyMessage =
    "Write about anything: how today went, something on your mind, or one good thing. If you're not sure where to start, I'm Stuck gives you a prompt.";
const _writeKey = Key('journal-write');
const _editorKey = Key('journal-editor');
const _saveKey = Key('journal-save');
const _closeKey = Key('journal-close');
const _cancelKey = Key('journal-cancel');
const _subjectKey = Key('journal-subject');
const _textKey = Key('journal-text');
const _phone = Size(kDesktopLayoutMinWidth - 200, 800);
const _desktop = Size(kDesktopLayoutMinWidth + 400, 800);
const _desktopStacked = Size(kDesktopLayoutMinWidth + 1, 800);
const _desktopWide = Size(kDesktopLayoutMinWidth + 800, 800);
const _desktopWider = Size(kDesktopLayoutMinWidth + 1000, 800);

void _expectRole(TextStyle? style, TextStyle? role) {
  expect(style?.fontSize, role?.fontSize);
  expect(style?.fontWeight, role?.fontWeight);
  expect(style?.height, role?.height);
  expect(style?.letterSpacing, role?.letterSpacing);
}

void _expectTextRole(WidgetTester tester, Finder finder, TextStyle? role) {
  _expectRole(tester.widget<Text>(finder).style, role);
}

const _phoneCoverBody =
    "Showing it is for this viewing only and won't change the private setting.";
const _desktopCoverBody =
    "The subject and text are hidden. Showing them is for this viewing only and won't change the private setting.";
const _revealSentence = 'Showing private content for this viewing';

void _expectDetailSubject(WidgetTester tester, Finder scope, String subject) {
  final headline = find.descendant(
    of: scope,
    matching: find.byKey(const Key('journal-detail-subject')),
  );
  expect(headline, findsOneWidget);
  expect(tester.widget<Text>(headline).data, subject);
  _expectTextRole(
    tester,
    headline,
    Theme.of(tester.element(headline)).textTheme.headlineSmall,
  );
}

void _expectPrivateHeadline(WidgetTester tester, Finder scope, Color color) {
  final headline = find.descendant(
    of: scope,
    matching: find.text('Private entry'),
  );
  expect(headline, findsOneWidget);
  _expectTextRole(
    tester,
    headline,
    Theme.of(tester.element(headline)).textTheme.headlineSmall,
  );
  expect(tester.widget<Text>(headline).style?.color, color);
  final lock = tester.widget<Icon>(
    find.descendant(of: scope, matching: find.byIcon(Icons.lock)),
  );
  expect(lock.size, 24);
  expect(lock.color, color);
}

void _expectPrivateCover(
  WidgetTester tester, {
  required Finder scope,
  required bool desktop,
  required ColorScheme scheme,
}) {
  final cover = find.descendant(
    of: scope,
    matching: find.byKey(const Key('journal-private-cover')),
  );
  expect(cover, findsOneWidget);
  final decoration =
      tester.widget<DecoratedBox>(cover).decoration as BoxDecoration;
  expect(decoration.color, scheme.surface);
  final metrics = Theme.of(tester.element(cover)).extension<AppMetrics>()!;
  expect(decoration.borderRadius, BorderRadius.circular(metrics.cardRadius));
  expect(
    find.descendant(
      of: cover,
      matching: find.byKey(const Key('journal-private-cover-border')),
    ),
    findsOneWidget,
  );
  final title = find.descendant(
    of: cover,
    matching: find.text('This entry is private'),
  );
  final body = find.descendant(
    of: cover,
    matching: find.text(desktop ? _desktopCoverBody : _phoneCoverBody),
  );
  final textTheme = Theme.of(tester.element(title)).textTheme;
  _expectTextRole(tester, title, textTheme.titleMedium);
  expect(tester.widget<Text>(title).style?.color, scheme.onSurface);
  _expectTextRole(tester, body, textTheme.bodyMedium);
  expect(tester.widget<Text>(body).style?.color, scheme.onSurfaceVariant);
  final icon = tester.widget<Icon>(
    find.descendant(of: cover, matching: find.byIcon(Icons.visibility_off)),
  );
  expect(icon.size, 44);
  expect(icon.color, scheme.onSurfaceVariant.withValues(alpha: 0.6));
  expect(
    find.descendant(
      of: cover,
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is Padding &&
            widget.padding ==
                (desktop
                    ? const EdgeInsets.symmetric(horizontal: 32, vertical: 48)
                    : const EdgeInsets.symmetric(horizontal: 20, vertical: 36)),
      ),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: cover,
      matching: find.byKey(const Key('journal-show-content')),
    ),
    findsOneWidget,
  );
  expect(find.byKey(const Key('journal-detail-card')), findsNothing);
}

void _expectPrivateBanner(
  WidgetTester tester, {
  required Finder scope,
  required bool desktop,
  required String subject,
  required ColorScheme scheme,
}) {
  final banner = find.descendant(
    of: scope,
    matching: find.byKey(const Key('journal-private-banner')),
  );
  expect(banner, findsOneWidget);
  final decoration =
      tester.widget<DecoratedBox>(banner).decoration as BoxDecoration;
  expect(decoration.color, scheme.surfaceContainerHigh);
  expect(
    decoration.borderRadius,
    BorderRadius.circular(
      Theme.of(tester.element(banner)).extension<AppMetrics>()!.rowRadius,
    ),
  );
  final subjectText = find.descendant(of: banner, matching: find.text(subject));
  final textTheme = Theme.of(tester.element(subjectText)).textTheme;
  _expectTextRole(tester, subjectText, textTheme.titleSmall);
  expect(
    tester.widget<Text>(subjectText).style?.color,
    scheme.onSurfaceVariant,
  );
  final sentence = find.descendant(
    of: banner,
    matching: find.text(_revealSentence),
  );
  if (desktop) {
    _expectTextRole(tester, sentence, textTheme.bodyMedium);
    expect(tester.widget<Text>(sentence).style?.color, scheme.onSurfaceVariant);
  } else {
    expect(sentence, findsNothing);
  }
  final icon = tester.widget<Icon>(
    find.descendant(of: banner, matching: find.byIcon(Icons.visibility)),
  );
  expect(icon.size, 20);
  expect(icon.color, scheme.onSurfaceVariant);
  expect(
    find.descendant(
      of: banner,
      matching: find.byKey(const Key('journal-hide')),
    ),
    findsOneWidget,
  );
  expect(find.byKey(const Key('journal-private-cover')), findsNothing);
}

void _expectDesktopDetailBlockAligned(WidgetTester tester, Key blockKey) {
  final pane = find.byKey(const Key('journal-detail-pane'));
  final block = tester.getRect(find.byKey(blockKey));
  final mood = tester.getRect(
    find.descendant(of: pane, matching: find.byType(MoodSwatch)),
  );
  final privacy = tester.getRect(find.byKey(const Key('journal-privacy')));
  expect(block.width, tester.getSize(pane).width - 64);
  expect(block.left, mood.left);
  expect(block.right, privacy.right);
}

void _expectDetailMood(
  WidgetTester tester, {
  required Finder scope,
  required String label,
  required String when,
  String? subject,
  String? privateHeadline,
}) {
  final swatch = find.descendant(of: scope, matching: find.byType(MoodSwatch));
  final node = tester.getSemantics(swatch);
  final data = node.getSemanticsData();
  expect(data.label, label);
  expect(data.flagsCollection.isButton, isFalse);
  expect(data.flagsCollection.isChecked, CheckedState.none);
  expect(data.flagsCollection.isSelected, Tristate.none);
  expect(data.hasAction(SemanticsAction.tap), isFalse);
  expect(
    tester.getSemantics(
      find.descendant(of: swatch, matching: find.text(label.split(' ').last)),
    ),
    same(node),
  );

  final whenNode = tester.getSemantics(
    find.descendant(of: scope, matching: find.text(when)),
  );
  expect(whenNode, isNot(same(node)));
  expect(whenNode.getSemanticsData().label, when);

  if (subject != null) {
    final subjectNode = tester.getSemantics(
      find.descendant(
        of: scope,
        matching: find.byKey(const Key('journal-detail-subject')),
      ),
    );
    expect(subjectNode, isNot(same(node)));
    expect(subjectNode.getSemanticsData().label, subject);
  }

  if (privateHeadline != null) {
    final headline = tester.getSemantics(
      find.descendant(of: scope, matching: find.text(privateHeadline)),
    );
    expect(headline, isNot(same(node)));
    expect(headline.getSemanticsData().label, privateHeadline);
  }
}

BorderSide _journalTabUnderline(WidgetTester tester, Key tabKey) {
  final box = tester.widget<DecoratedBox>(
    find.descendant(
      of: find.byKey(tabKey),
      matching: find.byType(DecoratedBox),
    ),
  );
  return (box.decoration as BoxDecoration).border!.bottom;
}

void _expectDesktopJournalTabBar(
  WidgetTester tester, {
  required Key selectedTab,
}) {
  final bar = tester.getRect(find.byKey(const Key('journal-tabs')));
  final screen = tester.getSize(find.byType(JournalScreen));
  final entries = tester.getRect(find.byKey(const Key('journal-tab-entries')));
  final mood = tester.getRect(find.byKey(const Key('journal-tab-mood')));
  final goal = tester.getRect(find.byKey(const Key('journal-tab-goal')));
  expect(bar.width, screen.width);
  expect(entries.left, bar.left + 20);
  expect(mood.left, entries.right);
  expect(goal.left, mood.right);
  expect(goal.right, lessThan(bar.right - 20));

  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-entries')),
      matching: find.byIcon(Icons.list),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-mood')),
      matching: find.byIcon(Icons.show_chart),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-goal')),
      matching: find.byIcon(Icons.flag),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-entries')),
      matching: find.text('Entries'),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-mood')),
      matching: find.text('Mood Trend'),
    ),
    findsOneWidget,
  );
  expect(
    find.descendant(
      of: find.byKey(const Key('journal-tab-goal')),
      matching: find.text('Journaling Goal'),
    ),
    findsOneWidget,
  );

  final scheme = Theme.of(tester.element(find.byKey(const Key('journal-tabs'))))
      .colorScheme;
  for (final tabKey in [
    const Key('journal-tab-entries'),
    const Key('journal-tab-mood'),
    const Key('journal-tab-goal'),
  ]) {
    final underline = _journalTabUnderline(tester, tabKey);
    expect(underline.width, 3);
    expect(
      underline.color,
      tabKey == selectedTab ? scheme.primary : Colors.transparent,
    );
  }
}

void _expectJournalTab(
  WidgetTester tester, {
  required Key tabKey,
  required String label,
  required Tristate selected,
}) {
  final tab = find.byKey(tabKey);
  final node = tester.getSemantics(tab);
  final data = node.getSemanticsData();
  expect(data.label, label);
  expect(data.flagsCollection.isButton, isTrue);
  expect(data.flagsCollection.isSelected, selected);
  expect(data.hasAction(SemanticsAction.tap), isTrue);
  expect(
    tester.getSemantics(find.descendant(of: tab, matching: find.text(label))),
    same(node),
  );
}

void _expectListRowButton(
  WidgetTester tester, {
  required String id,
  required String label,
  required Tristate selected,
  required String title,
  required String when,
  required String digit,
}) {
  final row = find.byKey(Key('journal-entry-$id'));
  final node = tester.getSemantics(row);
  final data = node.getSemanticsData();
  expect(data.label, label);
  expect(data.flagsCollection.isButton, isTrue);
  expect(data.flagsCollection.isSelected, selected);
  expect(data.hasAction(SemanticsAction.tap), isTrue);
  for (final text in [title, when, digit]) {
    expect(
      tester.getSemantics(find.descendant(of: row, matching: find.text(text))),
      same(node),
    );
  }
}

void _expectPrivateListRow(
  WidgetTester tester, {
  required Key rowKey,
  required Color labelColor,
}) {
  final row = find.byKey(rowKey);
  expect(
    find.descendant(of: row, matching: find.text('Quiet thought')),
    findsNothing,
  );
  final label = find.descendant(of: row, matching: find.text('Private entry'));
  expect(label, findsOneWidget);
  final textTheme = Theme.of(tester.element(label)).textTheme;
  _expectTextRole(tester, label, textTheme.titleMedium);
  final title = tester.widget<Text>(label);
  expect(title.maxLines, 1);
  expect(title.overflow, TextOverflow.ellipsis);
  expect(title.style?.color, labelColor);
  final lock = tester.widget<Icon>(
    find.descendant(of: row, matching: find.byIcon(Icons.lock)),
  );
  expect(lock.size, 16);
  expect(lock.color, labelColor);
  expect(
    tester
        .widget<MoodSwatch>(
          find.descendant(of: row, matching: find.byType(MoodSwatch)),
        )
        .mood,
    2,
  );
}

final _goalNow = DateTime(2026, 11, 14, 12);

JournalingGoal _dayGoal() => JournalingGoal.create(now: _goalNow);

class _FakeAuthService implements AuthService {
  @override
  Stream<bool> get signedIn => const Stream.empty();

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {}
}

Future<FakeJournalEntryRepository> _pumpJournalScreen(
  WidgetTester tester, {
  required Size size,
  FakeJournalEntryRepository? repository,
  FakePromptRepository? prompts,
  ThemeData? theme,
  DateTime Function()? clock,
  JournalingGoal? goal,
  bool goalFailed = false,
  FakeGoalRepository? goals,
  ValueChanged<JournalingGoal>? onGoalChanged,
  bool settle = true,
}) async {
  final entries = repository ?? FakeJournalEntryRepository();
  final promptRepository = prompts ?? FakePromptRepository();
  setLogicalViewportSize(tester, size);
  await tester.pumpWidget(
    TestAppServices(
      authService: _FakeAuthService(),
      journalEntries: entries,
      prompts: promptRepository,
      goals: goals,
      child: MaterialApp(
        theme: theme ?? AppTheme.light,
        home: JournalScreen(
          goal: goal,
          goalFailed: goalFailed,
          onGoalChanged: onGoalChanged,
          clock: clock ?? DateTime.now,
        ),
      ),
    ),
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return entries;
}

Future<void> _enterEntry(
  WidgetTester tester, {
  required String subject,
  required String text,
  required int mood,
}) async {
  await tester.enterText(find.byKey(_subjectKey), subject);
  await tester.enterText(find.byKey(_textKey), text);
  await tester.tap(find.byKey(Key('mood-option-$mood')));
  await tester.pump();
}

JournalEntry _entry({
  required String id,
  required String subject,
  required int mood,
  required String text,
  required String localDateTime,
  bool private = false,
  DateTime? createdAt,
}) {
  return JournalEntry.restore(
    id: id,
    subject: subject,
    mood: mood,
    text: text,
    private: private,
    localDateTime: localDateTime,
    createdAt: createdAt ?? DateTime.parse(localDateTime),
  );
}

FakeJournalEntryRepository _seededJournal() {
  return FakeJournalEntryRepository(
    entries: [
      _entry(
        id: 'today',
        subject: 'Early run',
        mood: 4,
        text: 'Moved early.',
        localDateTime: '2026-11-14T08:02:00',
      ),
      _entry(
        id: 'private',
        subject: 'Quiet thought',
        mood: 2,
        text: 'Line one\nstill one.\n\nLine two.',
        localDateTime: '2026-11-12T22:15:00',
        private: true,
      ),
      _entry(
        id: 'last-week',
        subject: 'Long call',
        mood: 4,
        text: 'Talked for an hour.',
        localDateTime: '2026-11-06T21:50:00',
      ),
    ],
  );
}

void main() {
  testWidgets(
    'Given an empty phone journal, when Write your first entry is tapped, then the full-screen editor opens and Close returns to the empty journal',
    (tester) async {
      await _pumpJournalScreen(tester, size: _phone);

      final title = find.byKey(const Key('journal-title'));
      expect(title, findsOneWidget);
      _expectTextRole(
        tester,
        title,
        Theme.of(tester.element(title)).textTheme.titleLarge,
      );
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(find.text(_emptyMessage), findsOneWidget);
      expect(find.text(_emptyAction), findsOneWidget);
      expect(find.byKey(_writeKey), findsNothing);
      expect(find.byType(AppBar), findsNothing);

      await tester.tap(find.text(_emptyAction));
      await tester.pumpAndSettle();

      expect(find.text('New entry'), findsOneWidget);
      expect(find.byKey(_closeKey), findsOneWidget);
      expect(find.byKey(_saveKey), findsOneWidget);
      expect(find.text('Cancel'), findsNothing);
      expect(find.byKey(_writeKey), findsNothing);
      expect(tester.getSize(find.byKey(_editorKey)), _phone);

      await tester.tap(find.byKey(_closeKey));
      await tester.pumpAndSettle();

      expect(find.byKey(_editorKey), findsNothing);
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(find.byKey(_writeKey), findsNothing);
    },
  );

  testWidgets(
    'Given the journal screen above the desktop layout minimum, when Write is tapped, then the dialog opens and Cancel returns to Write',
    (tester) async {
      await _pumpJournalScreen(tester, size: _desktop);

      await tester.tap(find.byKey(_writeKey));
      await tester.pumpAndSettle();

      expect(find.text('New journal entry'), findsOneWidget);
      expect(find.byKey(_cancelKey), findsOneWidget);
      expect(find.byKey(_saveKey), findsOneWidget);
      expect(find.byKey(_closeKey), findsOneWidget);

      await tester.tap(find.byKey(_cancelKey));
      await tester.pumpAndSettle();

      expect(find.byKey(_editorKey), findsNothing);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  testWidgets(
    'Given the desktop editor opened from Write, when Close is tapped, then Write returns',
    (tester) async {
      await _pumpJournalScreen(tester, size: _desktop);
      await tester.tap(find.byKey(_writeKey));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_closeKey));
      await tester.pumpAndSettle();

      expect(find.byKey(_editorKey), findsNothing);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  testWidgets(
    'Given a subject, mood, and text, when Save is tapped from the empty journal, then the trimmed public entry replaces the empty state and Write is shown',
    (tester) async {
      final entries = await _pumpJournalScreen(tester, size: _phone);
      await tester.tap(find.text(_emptyAction));
      await tester.pumpAndSettle();
      await _enterEntry(
        tester,
        subject: '  Note  ',
        text: '  hello  ',
        mood: 4,
      );

      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(entries.saves, [
        (subject: 'Note', mood: 4, text: 'hello', private: false),
      ]);
      expect(entries.updateCalls, 0);
      expect(find.byKey(_editorKey), findsNothing);
      expect(find.text(_emptyTitle), findsNothing);
      expect(find.text('Note'), findsOneWidget);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  testWidgets(
    'Given a save that fails, when Save is tapped from the empty journal, then the editor stays open and the failure snackbar is shown',
    (tester) async {
      final entries = FakeJournalEntryRepository()
        ..saveError = Exception('offline');
      await _pumpJournalScreen(tester, size: _phone, repository: entries);
      await tester.tap(find.text(_emptyAction));
      await tester.pumpAndSettle();
      await _enterEntry(tester, subject: 'Note', text: 'hello', mood: 5);

      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(find.byKey(_editorKey), findsOneWidget);
      expect(find.byKey(_writeKey), findsNothing);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      final message = find.text(_saveFailed);
      final theme = Theme.of(tester.element(find.byType(SnackBar)));
      expect(snackBar.behavior, SnackBarBehavior.floating);
      expect(snackBar.backgroundColor, isNull);
      expect(tester.widget<Text>(message).style, isNull);
      expect(
        theme.snackBarTheme.backgroundColor,
        theme.colorScheme.errorContainer,
      );
      final effective = DefaultTextStyle.of(tester.element(message)).style;
      expect(effective.color, theme.colorScheme.onErrorContainer);
      _expectRole(effective, theme.textTheme.bodyMedium);
      expect(entries.saves, hasLength(1));
      expect(entries.updateCalls, 0);
    },
  );

  testWidgets(
    'Given entries across this week and last week, when the phone journal is shown, then headings and rows are newest first',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );

      expect(find.text('THIS WEEK'), findsOneWidget);
      expect(find.text('LAST WEEK'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('THIS WEEK')).dy,
        lessThan(tester.getTopLeft(find.text('Early run')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Early run')).dy,
        lessThan(tester.getTopLeft(find.text('Private entry')).dy),
      );
      expect(
        tester.getTopLeft(find.text('Private entry')).dy,
        lessThan(tester.getTopLeft(find.text('LAST WEEK')).dy),
      );
      expect(find.text('Today · 8:02 AM'), findsOneWidget);
      expect(find.text('Thu, Nov 12 · 10:15 PM'), findsOneWidget);
      expect(find.text('Fri, Nov 6 · 9:50 PM'), findsOneWidget);
      expect(find.text('Quiet thought'), findsNothing);
      expect(find.text('Private entry'), findsOneWidget);
      expect(find.byKey(_writeKey), findsOneWidget);

      final heading = find.text('THIS WEEK');
      final subjectFinder = find.text('Early run');
      final when = find.text('Today · 8:02 AM');
      final textTheme = Theme.of(tester.element(heading)).textTheme;
      _expectTextRole(tester, heading, textTheme.labelSmall);
      _expectTextRole(tester, subjectFinder, textTheme.titleMedium);
      _expectTextRole(tester, when, textTheme.bodySmall);
      final subject = tester.widget<Text>(subjectFinder);
      expect(subject.maxLines, 1);
      expect(subject.overflow, TextOverflow.ellipsis);
      _expectPrivateListRow(
        tester,
        rowKey: const Key('journal-entry-private'),
        labelColor: AppTheme.light.colorScheme.onSurfaceVariant,
      );
    },
  );

  for (final desktop in [false, true]) {
    final form = desktop ? 'desktop' : 'phone';
    final size = desktop ? _desktop : _phone;
    final selected = desktop ? Tristate.isTrue : Tristate.none;
    final unselected = desktop ? Tristate.isFalse : Tristate.none;

    testWidgets(
      'Given a $form journal list, when it is shown, then each row is one button',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pumpJournalScreen(
          tester,
          size: size,
          repository: _seededJournal(),
          clock: () => DateTime(2026, 11, 14, 12),
        );

        _expectListRowButton(
          tester,
          id: 'today',
          label: 'Early run, Today · 8:02 AM, Mood 4',
          selected: selected,
          title: 'Early run',
          when: 'Today · 8:02 AM',
          digit: '4',
        );
        _expectListRowButton(
          tester,
          id: 'private',
          label: 'Private entry, Thu, Nov 12 · 10:15 PM, Mood 2',
          selected: unselected,
          title: 'Private entry',
          when: 'Thu, Nov 12 · 10:15 PM',
          digit: '2',
        );
        _expectListRowButton(
          tester,
          id: 'last-week',
          label: 'Long call, Fri, Nov 6 · 9:50 PM, Mood 4',
          selected: unselected,
          title: 'Long call',
          when: 'Fri, Nov 6 · 9:50 PM',
          digit: '4',
        );
        expect(find.text('Quiet thought'), findsNothing);
        final heading = tester.getSemantics(find.text('THIS WEEK'));
        expect(heading.getSemanticsData().label, 'THIS WEEK');
        expect(
          heading,
          isNot(
            same(
              tester.getSemantics(find.byKey(const Key('journal-entry-today'))),
            ),
          ),
        );

        handle.dispose();
      },
    );
  }

  for (final desktop in [false, true]) {
    final form = desktop ? 'desktop' : 'phone';
    final size = desktop ? _desktop : _phone;
    final earlyWhen = desktop
        ? 'Saturday, November 14, 2026 · 8:02 AM'
        : 'Saturday, November 14 · 8:02 AM';
    final privateWhen = desktop
        ? 'Thursday, November 12, 2026 · 10:15 PM'
        : 'Thursday, November 12 · 10:15 PM';

    testWidgets(
      'Given a $form entry detail, when it is shown, then the swatch is announced as Mood and the number',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pumpJournalScreen(
          tester,
          size: size,
          repository: _seededJournal(),
          clock: () => DateTime(2026, 11, 14, 12),
        );

        final scope = desktop
            ? find.byKey(const Key('journal-detail-pane'))
            : find.byKey(const Key('journal-entry-screen'));
        if (!desktop) {
          await tester.tap(find.byKey(const Key('journal-entry-today')));
          await tester.pumpAndSettle();
        }

        _expectDetailMood(
          tester,
          scope: scope,
          label: 'Mood 4',
          when: earlyWhen,
          subject: 'Early run',
        );

        if (!desktop) {
          await tester.tap(find.byKey(const Key('journal-back')));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.byKey(const Key('journal-entry-private')));
        await tester.pumpAndSettle();

        _expectDetailMood(
          tester,
          scope: scope,
          label: 'Mood 2',
          when: privateWhen,
          privateHeadline: 'Private entry',
        );

        await tester.tap(find.byKey(const Key('journal-show-content')));
        await tester.pumpAndSettle();

        _expectDetailMood(
          tester,
          scope: scope,
          label: 'Mood 2',
          when: privateWhen,
          subject: 'Quiet thought',
        );

        handle.dispose();
      },
    );
  }

  testWidgets(
    'Given a phone journal entry, when its row is tapped, then the first frame already shows the subject',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );

      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pump();

      final screen = find.byKey(
        const Key('journal-entry-screen'),
        skipOffstage: false,
      );
      expect(
        find.descendant(
          of: screen,
          matching: find.text('Early run', skipOffstage: false),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a private entry, when its row is tapped, then Show Content reveals it for that viewing and Back returns to the list',
    (tester) async {
      final repository = await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );

      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-entry-screen')), findsOneWidget);
      expect(find.text('Sat, Nov 14'), findsOneWidget);
      expect(find.text('Saturday, November 14 · 8:02 AM'), findsOneWidget);
      expect(find.text('Early run'), findsOneWidget);
      expect(find.text('Moved early.'), findsOneWidget);
      final entry = find.byKey(const Key('journal-entry-screen'));
      final entryTheme = Theme.of(tester.element(entry)).textTheme;
      final barTitle = find.text('Sat, Nov 14');
      final when = find.text('Saturday, November 14 · 8:02 AM');
      final subject = find.text('Early run');
      final paragraph = find.text('Moved early.');
      _expectTextRole(tester, barTitle, entryTheme.titleLarge);
      _expectTextRole(tester, when, entryTheme.labelMedium);
      expect(
        tester.widget<Text>(when).style?.color,
        AppTheme.light.colorScheme.onSurfaceVariant,
      );
      _expectTextRole(tester, subject, entryTheme.headlineSmall);
      _expectTextRole(tester, paragraph, entryTheme.bodyLarge);
      expect(find.byType(AppBar), findsNothing);
      final todaySwatch = tester.widget<MoodSwatch>(
        find.descendant(
          of: find.byKey(const Key('journal-entry-screen')),
          matching: find.byType(MoodSwatch),
        ),
      );
      expect(todaySwatch.mood, 4);
      expect(todaySwatch.size, MoodSwatchSize.large);
      expect(
        tester.getSize(find.byKey(const Key('journal-back'))),
        const Size(48, 48),
      );

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-entry-screen')), findsNothing);
      expect(find.byKey(const Key('journal-list')), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      final screen = find.byKey(const Key('journal-entry-screen'));
      final scheme = AppTheme.light.colorScheme;
      _expectPrivateCover(
        tester,
        scope: screen,
        desktop: false,
        scheme: scheme,
      );
      _expectPrivateHeadline(tester, screen, scheme.onSurfaceVariant);
      expect(find.text('Quiet thought'), findsNothing);
      expect(find.text('Line one\nstill one.'), findsNothing);
      expect(find.text('Line two.'), findsNothing);
      expect(find.text('Thursday, November 12 · 10:15 PM'), findsOneWidget);
      final swatch = tester.widget<MoodSwatch>(
        find.descendant(of: screen, matching: find.byType(MoodSwatch)),
      );
      expect(swatch.mood, 2);
      expect(swatch.size, MoodSwatchSize.large);
      final detail = tester.widget<Column>(
        find
            .descendant(
              of: find.byType(JournalEntryDetail),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(detail.spacing, 14);

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();

      _expectPrivateBanner(
        tester,
        scope: screen,
        desktop: false,
        subject: 'Quiet thought',
        scheme: scheme,
      );
      _expectDetailSubject(tester, screen, 'Quiet thought');
      expect(
        find.descendant(of: screen, matching: find.text('Private entry')),
        findsNothing,
      );
      expect(find.text('Line one\nstill one.'), findsOneWidget);
      expect(find.text('Line two.'), findsOneWidget);
      expect(repository.updates, isEmpty);
      expect(repository.saves, isEmpty);

      await tester.tap(find.byKey(const Key('journal-hide')));
      await tester.pumpAndSettle();

      _expectPrivateCover(
        tester,
        scope: screen,
        desktop: false,
        scheme: scheme,
      );
      expect(find.text('Quiet thought'), findsNothing);
      expect(find.text('Line one\nstill one.'), findsNothing);
      expect(repository.updates, isEmpty);

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      _expectPrivateCover(
        tester,
        scope: find.byKey(const Key('journal-entry-screen')),
        desktop: false,
        scheme: scheme,
      );
      expect(find.text('Quiet thought'), findsNothing);
      expect(repository.updates, isEmpty);
    },
  );

  testWidgets(
    'Given the first watch event is held, when the phone journal is shown, then loading hides the empty journal',
    (tester) async {
      final hold = Completer<void>();
      final repository = FakeJournalEntryRepository()..holdWatch = hold;
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        settle: false,
      );

      expect(find.byKey(const Key('journal-loading')), findsOneWidget);
      expect(find.text(_emptyTitle), findsNothing);
      expect(find.byKey(const Key('journal-list')), findsNothing);

      hold.complete();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-loading')), findsNothing);
      expect(find.text(_emptyTitle), findsOneWidget);
    },
  );

  testWidgets(
    'Given watch fails, when the phone journal is shown, then the load snackbar is shown and the list and empty journal stay hidden',
    (tester) async {
      final repository = FakeJournalEntryRepository()
        ..watchError = Exception('offline');
      await _pumpJournalScreen(tester, size: _phone, repository: repository);

      expect(find.text(_loadFailed), findsOneWidget);
      expect(find.byKey(const Key('journal-list')), findsNothing);
      expect(find.text(_emptyTitle), findsNothing);
      expect(find.byKey(_writeKey), findsNothing);
      final snackBar = tester.widget<SnackBar>(find.byType(SnackBar));
      final message = find.text(_loadFailed);
      final theme = Theme.of(tester.element(find.byType(SnackBar)));
      final scheme = theme.colorScheme;
      expect(snackBar.behavior, SnackBarBehavior.floating);
      expect(snackBar.backgroundColor, isNull);
      expect(tester.widget<Text>(message).style, isNull);
      expect(theme.snackBarTheme.backgroundColor, scheme.errorContainer);
      final effective = DefaultTextStyle.of(tester.element(message)).style;
      expect(effective.color, scheme.onErrorContainer);
      _expectRole(effective, theme.textTheme.bodyMedium);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} phone journal with entries, when it is shown, then the row, heading, and Write use the scheme colors',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _phone,
          theme: theme,
          repository: FakeJournalEntryRepository(
            entries: [
              _entry(
                id: 'today',
                subject: 'Early run',
                mood: 4,
                text: 'Moved early.',
                localDateTime: '2026-11-14T08:02:00',
              ),
              _entry(
                id: 'private',
                subject: 'Quiet thought',
                mood: 2,
                text: 'Hidden line.',
                localDateTime: '2026-11-12T22:15:00',
                private: true,
              ),
            ],
          ),
          clock: () => DateTime(2026, 11, 14, 12),
        );

        final scheme = theme.colorScheme;
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find.byKey(const Key('journal-entry-decoration-today')),
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.border, Border.all(color: scheme.outlineVariant));
        _expectPrivateListRow(
          tester,
          rowKey: const Key('journal-entry-private'),
          labelColor: scheme.onSurfaceVariant,
        );
        expect(
          tester.widget<Text>(find.text('THIS WEEK')).style?.color,
          scheme.onSurfaceVariant,
        );
        expect(
          tester.widget<Text>(find.text('Today · 8:02 AM')).style?.color,
          scheme.onSurfaceVariant,
        );
        final button = tester.widget<FloatingActionButton>(
          find.byKey(_writeKey),
        );
        final fabTheme = Theme.of(tester.element(find.byKey(_writeKey)))
            .floatingActionButtonTheme;
        expect(button.backgroundColor, isNull);
        expect(button.foregroundColor, isNull);
        expect(fabTheme.backgroundColor, scheme.primaryContainer);
        expect(fabTheme.foregroundColor, scheme.onPrimaryContainer);
      },
    );
  }

  Finder inPane(Key pane, String text) {
    return find.descendant(of: find.byKey(pane), matching: find.text(text));
  }

  testWidgets(
    'Given an empty desktop journal, when either Write action is tapped, then the editor dialog opens and dismissing it returns to the header',
    (tester) async {
      await _pumpJournalScreen(tester, size: _desktop);

      final headerTitle = find.descendant(
        of: find.byKey(const Key('journal-header')),
        matching: find.byKey(const Key('journal-title')),
      );
      final emptyList = find.text('No entries yet.');
      expect(find.byKey(const Key('journal-header')), findsOneWidget);
      expect(emptyList, findsOneWidget);
      _expectTextRole(
        tester,
        headerTitle,
        Theme.of(tester.element(headerTitle)).textTheme.titleLarge,
      );
      _expectTextRole(
        tester,
        emptyList,
        Theme.of(tester.element(emptyList)).textTheme.bodyMedium,
      );
      expect(
        tester.widget<Text>(emptyList).style?.color,
        AppTheme.light.colorScheme.onSurfaceVariant,
      );
      expect(find.text(_emptyTitle), findsOneWidget);
      expect(find.text(_emptyMessage), findsOneWidget);
      expect(find.text(_emptyAction), findsOneWidget);
      expect(find.byKey(_writeKey), findsOneWidget);
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(
        tester.getSize(find.byKey(const Key('journal-list-pane'))).width,
        380,
      );
      expect(
        tester.getSize(find.byKey(const Key('journal-header'))).height,
        greaterThanOrEqualTo(72),
      );

      await tester.tap(find.text(_emptyAction));
      await tester.pumpAndSettle();
      expect(find.text('New journal entry'), findsOneWidget);
      await tester.tap(find.byKey(_cancelKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_editorKey), findsNothing);
      expect(find.byKey(_writeKey), findsOneWidget);

      await tester.tap(find.byKey(_writeKey));
      await tester.pumpAndSettle();
      expect(find.text('New journal entry'), findsOneWidget);
      await tester.tap(find.byKey(_closeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(_editorKey), findsNothing);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  testWidgets(
    'Given desktop entries, when an older row is selected and a newer entry is saved, then the older detail stays and the new subject leads the list',
    (tester) async {
      final repository = await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );

      expect(
        inPane(
          const Key('journal-detail-pane'),
          'Saturday, November 14, 2026 · 8:02 AM',
        ),
        findsOneWidget,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Early run'),
        findsOneWidget,
      );
      final subject = inPane(const Key('journal-detail-pane'), 'Early run');
      final heading = inPane(const Key('journal-list-pane'), 'THIS WEEK');
      final textTheme = Theme.of(tester.element(subject)).textTheme;
      _expectTextRole(tester, subject, textTheme.headlineSmall);
      _expectTextRole(tester, heading, textTheme.labelSmall);
      final swatch = tester.widget<MoodSwatch>(
        find.descendant(
          of: find.byKey(const Key('journal-detail-pane')),
          matching: find.byType(MoodSwatch),
        ),
      );
      expect(swatch.size, MoodSwatchSize.large);
      expect(find.text('Moved early.'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const Key('journal-detail-card'))).width,
        tester.getSize(find.byKey(const Key('journal-detail-pane'))).width - 64,
      );
      expect(
        inPane(const Key('journal-list-pane'), 'Quiet thought'),
        findsNothing,
      );
      _expectPrivateListRow(
        tester,
        rowKey: const Key('journal-entry-private'),
        labelColor: AppTheme.light.colorScheme.onSurfaceVariant,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-entry-private')),
          matching: find.text('Thu, Nov 12 · 10:15 PM'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      final detailPane = find.byKey(const Key('journal-detail-pane'));
      final scheme = AppTheme.light.colorScheme;
      _expectPrivateCover(
        tester,
        scope: detailPane,
        desktop: true,
        scheme: scheme,
      );
      _expectPrivateHeadline(tester, detailPane, scheme.onSurfaceVariant);
      expect(
        inPane(const Key('journal-detail-pane'), 'Quiet thought'),
        findsNothing,
      );
      expect(find.text('Line one\nstill one.'), findsNothing);
      expect(find.text('Line two.'), findsNothing);
      expect(
        inPane(
          const Key('journal-detail-pane'),
          'Thursday, November 12, 2026 · 10:15 PM',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<MoodSwatch>(
              find.descendant(
                of: detailPane,
                matching: find.byType(MoodSwatch),
              ),
            )
            .mood,
        2,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Early run'),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();

      _expectPrivateBanner(
        tester,
        scope: detailPane,
        desktop: true,
        subject: 'Quiet thought',
        scheme: scheme,
      );
      _expectDetailSubject(tester, detailPane, 'Quiet thought');
      expect(
        inPane(const Key('journal-detail-pane'), 'Private entry'),
        findsNothing,
      );
      expect(find.text('Line one\nstill one.'), findsOneWidget);
      expect(find.text('Line two.'), findsOneWidget);
      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(repository.updates, isEmpty);
      expect(repository.saves, isEmpty);

      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      _expectPrivateCover(
        tester,
        scope: detailPane,
        desktop: true,
        scheme: scheme,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Quiet thought'),
        findsNothing,
      );
      expect(repository.updates, isEmpty);

      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_writeKey));
      await tester.pumpAndSettle();
      await _enterEntry(tester, subject: 'Later note', text: 'hello', mood: 3);
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(repository.saves, [
        (subject: 'Later note', mood: 3, text: 'hello', private: false),
      ]);
      expect(
        inPane(const Key('journal-detail-pane'), 'Long call'),
        findsOneWidget,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Later note'),
        findsNothing,
      );
      expect(
        tester
            .getTopLeft(inPane(const Key('journal-list-pane'), 'Later note'))
            .dy,
        lessThan(
          tester
              .getTopLeft(inPane(const Key('journal-list-pane'), 'Early run'))
              .dy,
        ),
      );
    },
  );

  testWidgets(
    'Given a wide desktop journal, when a public entry is shown, then the detail card fills the pane and grows with the window',
    (tester) async {
      final repository = _seededJournal();
      await _pumpJournalScreen(
        tester,
        size: _desktopWide,
        repository: repository,
        clock: () => DateTime(2026, 11, 14, 12),
      );

      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-detail-card'),
      );
      final wideWidth = tester
          .getSize(find.byKey(const Key('journal-detail-card')))
          .width;

      await _pumpJournalScreen(
        tester,
        size: _desktopWider,
        repository: repository,
        clock: () => DateTime(2026, 11, 14, 12),
      );

      expect(
        tester.getSize(find.byKey(const Key('journal-detail-card'))).width,
        greaterThan(wideWidth),
      );
      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-detail-card'),
      );
    },
  );

  testWidgets(
    'Given a wide desktop private entry, when content is hidden and then shown, then the cover, banner, and card fill the pane and grow with the window',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktopWide,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-private-cover'),
      );
      final coverWidth = tester
          .getSize(find.byKey(const Key('journal-private-cover')))
          .width;

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();

      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-private-banner'),
      );
      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-detail-card'),
      );
      final bannerWidth = tester
          .getSize(find.byKey(const Key('journal-private-banner')))
          .width;
      final cardWidth = tester
          .getSize(find.byKey(const Key('journal-detail-card')))
          .width;

      setLogicalViewportSize(tester, _desktopWider);
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const Key('journal-private-banner'))).width,
        greaterThan(bannerWidth),
      );
      expect(
        tester.getSize(find.byKey(const Key('journal-detail-card'))).width,
        greaterThan(cardWidth),
      );
      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-private-banner'),
      );
      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-detail-card'),
      );

      await tester.tap(find.byKey(const Key('journal-hide')));
      await tester.pumpAndSettle();

      expect(
        tester.getSize(find.byKey(const Key('journal-private-cover'))).width,
        greaterThan(coverWidth),
      );
      _expectDesktopDetailBlockAligned(
        tester,
        const Key('journal-private-cover'),
      );
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} desktop journal with entries, when the newest row is selected, then the row and detail card use the scheme colors',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _desktop,
          theme: theme,
          repository: FakeJournalEntryRepository(
            entries: [
              _entry(
                id: 'private',
                subject: 'Quiet thought',
                mood: 2,
                text: 'Hidden line.',
                localDateTime: '2026-11-14T10:15:00',
                private: true,
              ),
              _entry(
                id: 'today',
                subject: 'Early run',
                mood: 4,
                text: 'Moved early.',
                localDateTime: '2026-11-14T08:02:00',
              ),
            ],
          ),
          clock: () => DateTime(2026, 11, 14, 12),
        );

        final scheme = theme.colorScheme;
        final decoration =
            tester
                    .widget<DecoratedBox>(
                      find.byKey(const Key('journal-entry-decoration-private')),
                    )
                    .decoration
                as BoxDecoration;
        expect(decoration.color, scheme.primaryContainer);
        expect(decoration.border, Border.all(color: scheme.primary, width: 2));
        _expectPrivateListRow(
          tester,
          rowKey: const Key('journal-entry-private'),
          labelColor: scheme.onSurfaceVariant,
        );
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byKey(const Key('journal-entry-private')),
                  matching: find.text('Today · 10:15 AM'),
                ),
              )
              .style
              ?.color,
          scheme.onPrimaryContainer,
        );
        final publicSubject = find.descendant(
          of: find.byKey(const Key('journal-entry-today')),
          matching: find.text('Early run'),
        );
        expect(
          tester.widget<Text>(publicSubject).style?.color,
          Theme.of(tester.element(publicSubject)).textTheme.titleMedium?.color,
        );
        expect(
          tester
              .widget<Text>(
                find.descendant(
                  of: find.byKey(const Key('journal-entry-today')),
                  matching: find.text('Today · 8:02 AM'),
                ),
              )
              .style
              ?.color,
          scheme.onSurfaceVariant,
        );
        final detailPane = find.byKey(const Key('journal-detail-pane'));
        _expectPrivateCover(
          tester,
          scope: detailPane,
          desktop: true,
          scheme: scheme,
        );
        _expectPrivateHeadline(tester, detailPane, scheme.onSurfaceVariant);

        await tester.tap(find.byKey(const Key('journal-show-content')));
        await tester.pumpAndSettle();

        _expectPrivateBanner(
          tester,
          scope: detailPane,
          desktop: true,
          subject: 'Quiet thought',
          scheme: scheme,
        );
        final card =
            tester
                    .widget<DecoratedBox>(
                      find.byKey(const Key('journal-detail-card')),
                    )
                    .decoration
                as BoxDecoration;
        expect(card.color, scheme.surface);
        expect(card.border, Border.all(color: scheme.outlineVariant));
      },
    );
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} private phone entry, when it opens and Show Content is tapped, then the cover and banner use the scheme colors',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _phone,
          theme: theme,
          repository: FakeJournalEntryRepository(
            entries: [
              _entry(
                id: 'private',
                subject: 'Quiet thought',
                mood: 2,
                text: 'Hidden line.',
                localDateTime: '2026-11-12T22:15:00',
                private: true,
              ),
            ],
          ),
          clock: () => DateTime(2026, 11, 14, 12),
        );
        await tester.tap(find.byKey(const Key('journal-entry-private')));
        await tester.pumpAndSettle();

        final screen = find.byKey(const Key('journal-entry-screen'));
        _expectPrivateCover(
          tester,
          scope: screen,
          desktop: false,
          scheme: theme.colorScheme,
        );
        _expectPrivateHeadline(
          tester,
          screen,
          theme.colorScheme.onSurfaceVariant,
        );

        await tester.tap(find.byKey(const Key('journal-show-content')));
        await tester.pumpAndSettle();

        _expectPrivateBanner(
          tester,
          scope: screen,
          desktop: false,
          subject: 'Quiet thought',
          scheme: theme.colorScheme,
        );
      },
    );
  }

  const openNote = 'Editable until 8:02 AM tomorrow';
  final noon = DateTime(2026, 11, 14, 12);

  void expectNoDelete() {
    expect(find.text('Delete'), findsNothing);
    expect(find.byIcon(Icons.delete), findsNothing);
  }

  Finder inScreen(Key screen, Finder matching) {
    return find.descendant(of: find.byKey(screen), matching: matching);
  }

  testWidgets(
    'Given a phone public entry, when detail opens, then the paragraph column keeps the 16px side padding',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => DateTime(2026, 11, 14, 12),
      );
      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pumpAndSettle();

      final paragraph = tester.getRect(find.text('Moved early.'));
      final detail = tester.getRect(
        find
            .descendant(
              of: find.byType(JournalEntryDetail),
              matching: find.byType(Column),
            )
            .first,
      );
      expect(paragraph.left, 16);
      expect(detail.left, 16);
      expect(detail.right, _phone.width - 16);
    },
  );

  testWidgets(
    'Given the November 14 entry viewed at noon, when the phone detail opens, then Edit and the note are shown, and a November 12 entry has neither',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => noon,
      );

      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsOneWidget);
      expect(find.byKey(const Key('journal-edit')), findsOneWidget);
      expectNoDelete();

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsNothing);
      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(find.byIcon(Icons.schedule), findsNothing);
      expectNoDelete();

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-edit')), findsNothing);
      _expectDetailSubject(
        tester,
        find.byKey(const Key('journal-entry-screen')),
        'Quiet thought',
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-private-banner')),
          matching: find.text('Quiet thought'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given the wall clock and the creation timestamp disagree, when the phone detail opens, then Edit follows the creation timestamp',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        clock: () => noon,
        repository: FakeJournalEntryRepository(
          entries: [
            _entry(
              id: 'old-wall',
              subject: 'Old wall',
              mood: 3,
              text: 'Still new.',
              localDateTime: '2026-11-01T08:00:00',
              createdAt: DateTime(2026, 11, 14, 8, 2),
            ),
            _entry(
              id: 'fresh-wall',
              subject: 'Fresh wall',
              mood: 3,
              text: 'Already old.',
              localDateTime: '2026-11-14T08:02:00',
              createdAt: DateTime(2026, 11, 1, 8),
            ),
          ],
        ),
      );

      await tester.tap(find.byKey(const Key('journal-entry-old-wall')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsOneWidget);
      expect(find.byKey(const Key('journal-edit')), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-fresh-wall')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsNothing);
      expect(find.byKey(const Key('journal-edit')), findsNothing);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} phone detail inside the window, when it is shown, then the note and Edit use the scheme colors',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _phone,
          theme: theme,
          repository: _seededJournal(),
          clock: () => noon,
        );
        await tester.tap(find.byKey(const Key('journal-entry-today')));
        await tester.pumpAndSettle();

        final scheme = theme.colorScheme;
        final note = find.text(openNote);
        _expectTextRole(
          tester,
          note,
          Theme.of(tester.element(note)).textTheme.bodySmall,
        );
        expect(tester.widget<Text>(note).style?.color, scheme.onSurfaceVariant);
        final schedule = tester.widget<Icon>(
          inScreen(
            const Key('journal-editable-until'),
            find.byIcon(Icons.schedule),
          ),
        );
        expect(schedule.size, 16);
        expect(schedule.color, scheme.onSurfaceVariant);
        final edit = tester.widget<Icon>(
          inScreen(const Key('journal-edit'), find.byIcon(Icons.edit)),
        );
        expect(edit.color, scheme.onSurfaceVariant);
        expect(
          tester.getSize(find.byKey(const Key('journal-edit'))),
          const Size(48, 48),
        );
      },
    );
  }

  testWidgets(
    'Given a private phone entry inside the window, when Edit saves new fields, then the detail updates and the original time and private flag stay',
    (tester) async {
      const when = 'Saturday, November 14 · 8:02 AM';
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'private-open',
            subject: 'Quiet thought',
            mood: 2,
            text: 'Hidden line.',
            localDateTime: '2026-11-14T08:02:00',
            private: true,
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        clock: () => noon,
      );
      await tester.tap(find.byKey(const Key('journal-entry-private-open')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(find.text(openNote), findsOneWidget);
      expect(find.text('Hidden line.'), findsNothing);

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();
      expect(repository.updates, isEmpty);
      await tester.tap(find.byKey(const Key('journal-edit')));
      await tester.pumpAndSettle();

      expect(find.text('New entry'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_subjectKey)).controller?.text,
        'Quiet thought',
      );
      expect(
        tester.widget<TextField>(find.byKey(_textKey)).controller?.text,
        'Hidden line.',
      );
      expectNoDelete();

      await _enterEntry(
        tester,
        subject: 'Revised',
        text: 'Updated line.',
        mood: 5,
      );
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(repository.saves, isEmpty);
      expect(repository.updates, [
        (subject: 'Revised', mood: 5, text: 'Updated line.', private: true),
      ]);
      expect(find.byKey(const Key('journal-entry-screen')), findsOneWidget);
      _expectDetailSubject(
        tester,
        find.byKey(const Key('journal-entry-screen')),
        'Revised',
      );
      expect(
        inScreen(const Key('journal-entry-screen'), find.text('Private entry')),
        findsNothing,
      );
      expect(
        inScreen(const Key('journal-private-banner'), find.text('Revised')),
        findsOneWidget,
      );
      expect(find.text(when), findsOneWidget);
      expect(find.text('Updated line.'), findsOneWidget);
      final swatch = tester.widget<MoodSwatch>(
        inScreen(const Key('journal-entry-screen'), find.byType(MoodSwatch)),
      );
      expect(swatch.mood, 5);
    },
  );

  testWidgets(
    'Given the November 14 entry viewed at noon, when the desktop detail is shown, then Edit and the note are shown, and a November 6 entry has neither',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        clock: () => noon,
      );

      expect(
        inPane(const Key('journal-detail-pane'), openNote),
        findsOneWidget,
      );
      expect(inPane(const Key('journal-detail-pane'), 'Edit'), findsOneWidget);
      expectNoDelete();

      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsNothing);
      expect(inPane(const Key('journal-detail-pane'), 'Edit'), findsNothing);
      expect(find.byIcon(Icons.schedule), findsNothing);
      expectNoDelete();
    },
  );

  testWidgets(
    'Given the wall clock and the creation timestamp disagree, when the desktop detail is shown, then Edit follows the creation timestamp',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        clock: () => noon,
        repository: FakeJournalEntryRepository(
          entries: [
            _entry(
              id: 'old-wall',
              subject: 'Old wall',
              mood: 3,
              text: 'Still new.',
              localDateTime: '2026-11-01T08:00:00',
              createdAt: DateTime(2026, 11, 14, 8, 2),
            ),
            _entry(
              id: 'fresh-wall',
              subject: 'Fresh wall',
              mood: 3,
              text: 'Already old.',
              localDateTime: '2026-11-14T08:02:00',
              createdAt: DateTime(2026, 11, 1, 8),
            ),
          ],
        ),
      );

      expect(
        inPane(const Key('journal-detail-pane'), openNote),
        findsOneWidget,
      );
      expect(find.byKey(const Key('journal-edit')), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-entry-fresh-wall')));
      await tester.pumpAndSettle();

      expect(find.text(openNote), findsNothing);
      expect(find.byKey(const Key('journal-edit')), findsNothing);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} desktop detail inside the window, when it is shown, then the note and Edit use the scheme colors',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _desktop,
          theme: theme,
          repository: _seededJournal(),
          clock: () => noon,
        );

        final scheme = theme.colorScheme;
        final note = inPane(const Key('journal-detail-pane'), openNote);
        _expectTextRole(
          tester,
          note,
          Theme.of(tester.element(note)).textTheme.bodySmall,
        );
        expect(tester.widget<Text>(note).style?.color, scheme.onSurfaceVariant);
        final schedule = tester.widget<Icon>(
          inScreen(
            const Key('journal-editable-until'),
            find.byIcon(Icons.schedule),
          ),
        );
        expect(schedule.size, 16);
        expect(schedule.color, scheme.onSurfaceVariant);
        final button = tester.widget<OutlinedButton>(
          find.byKey(const Key('journal-edit')),
        );
        expect(button.style?.foregroundColor?.resolve({}), scheme.primary);
        expect(button.style?.side?.resolve({})?.color, scheme.outline);
      },
    );
  }

  testWidgets(
    'Given a private desktop entry inside the window, when Edit saves new fields, then the detail updates and the original time and private flag stay',
    (tester) async {
      const when = 'Saturday, November 14, 2026 · 8:02 AM';
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'private-open',
            subject: 'Quiet thought',
            mood: 2,
            text: 'Hidden line.',
            localDateTime: '2026-11-14T08:02:00',
            private: true,
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: repository,
        clock: () => noon,
      );

      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(
        inPane(const Key('journal-detail-pane'), openNote),
        findsOneWidget,
      );
      expect(find.text('Hidden line.'), findsNothing);

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();
      expect(repository.updates, isEmpty);
      await tester.tap(find.byKey(const Key('journal-edit')));
      await tester.pumpAndSettle();

      expect(find.text('New journal entry'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byKey(_subjectKey)).controller?.text,
        'Quiet thought',
      );
      expect(
        tester.widget<TextField>(find.byKey(_textKey)).controller?.text,
        'Hidden line.',
      );
      expectNoDelete();

      await _enterEntry(
        tester,
        subject: 'Revised',
        text: 'Updated line.',
        mood: 5,
      );
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(repository.saves, isEmpty);
      expect(repository.updates, [
        (subject: 'Revised', mood: 5, text: 'Updated line.', private: true),
      ]);
      expect(find.byKey(_editorKey), findsNothing);
      _expectDetailSubject(
        tester,
        find.byKey(const Key('journal-detail-pane')),
        'Revised',
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Private entry'),
        findsNothing,
      );
      expect(
        inPane(const Key('journal-private-banner'), 'Revised'),
        findsOneWidget,
      );
      expect(inPane(const Key('journal-detail-pane'), when), findsOneWidget);
      expect(find.text('Updated line.'), findsOneWidget);
      final swatch = tester.widget<MoodSwatch>(
        inScreen(const Key('journal-detail-pane'), find.byType(MoodSwatch)),
      );
      expect(swatch.mood, 5);
    },
  );

  const phoneToday = 'Saturday, November 14 · 8:02 AM';
  const desktopToday = 'Saturday, November 14, 2026 · 8:02 AM';
  const phonePrivateWhen = 'Thursday, November 12 · 10:15 PM';
  const desktopPrivateWhen = 'Thursday, November 12, 2026 · 10:15 PM';
  const phonePastWhen = 'Friday, November 6 · 9:50 PM';
  const desktopPastWhen = 'Friday, November 6, 2026 · 9:50 PM';

  testWidgets(
    'Given a phone entry inside or past the window, when privacy is toggled, then the flag flips and the writing hides or shows',
    (tester) async {
      final repository = await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => noon,
      );

      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pumpAndSettle();
      expect(find.text('Make Private'), findsOneWidget);
      expect(find.byIcon(Icons.lock), findsWidgets);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates, [
        (subject: 'Early run', mood: 4, text: 'Moved early.', private: true),
      ]);
      expect(find.text(phoneToday), findsOneWidget);
      _expectPrivateCover(
        tester,
        scope: find.byKey(const Key('journal-entry-screen')),
        desktop: false,
        scheme: AppTheme.light.colorScheme,
      );
      expect(find.text('Early run'), findsNothing);
      expect(find.text('Moved early.'), findsNothing);

      expect(find.text('Make Public'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();
      expect(find.text('Make Public'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-hide')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates, [
        (subject: 'Early run', mood: 4, text: 'Moved early.', private: true),
        (subject: 'Early run', mood: 4, text: 'Moved early.', private: false),
      ]);
      expect(find.text('Early run'), findsOneWidget);
      expect(find.text('Moved early.'), findsOneWidget);
      expect(find.text(phoneToday), findsOneWidget);
      expect(find.byKey(const Key('journal-private-cover')), findsNothing);

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();

      expect(find.text('Make Public'), findsOneWidget);
      expect(find.byIcon(Icons.lock_open), findsOneWidget);
      expect(find.text('Quiet thought'), findsNothing);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates.last.private, isFalse);
      expect(repository.updates.last.subject, 'Quiet thought');
      expect(repository.updates.last.text, 'Line one\nstill one.\n\nLine two.');
      expect(repository.updates.last.mood, 2);
      expect(find.text('Quiet thought'), findsOneWidget);
      expect(find.text('Line one\nstill one.'), findsOneWidget);
      expect(find.text('Line two.'), findsOneWidget);
      expect(find.text(phonePrivateWhen), findsOneWidget);
      expect(find.byKey(const Key('journal-private-cover')), findsNothing);

      await tester.tap(find.byKey(const Key('journal-back')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(find.text('Make Private'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates.last.private, isTrue);
      expect(repository.updates.last.subject, 'Long call');
      expect(find.text(phonePastWhen), findsOneWidget);
      expect(find.text('Long call'), findsNothing);
      expect(find.byKey(const Key('journal-private-cover')), findsOneWidget);
    },
  );

  testWidgets(
    'Given a desktop entry inside or past the window, when privacy is toggled, then the flag flips and the writing hides or shows',
    (tester) async {
      final repository = await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        clock: () => noon,
      );
      final detail = find.byKey(const Key('journal-detail-pane'));

      expect(find.text('Make Private'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates, [
        (subject: 'Early run', mood: 4, text: 'Moved early.', private: true),
      ]);
      expect(
        inPane(const Key('journal-detail-pane'), desktopToday),
        findsOneWidget,
      );
      _expectPrivateCover(
        tester,
        scope: detail,
        desktop: true,
        scheme: AppTheme.light.colorScheme,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Early run'),
        findsNothing,
      );

      expect(find.text('Make Public'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates.last.private, isFalse);
      expect(
        inPane(const Key('journal-detail-pane'), 'Early run'),
        findsOneWidget,
      );
      expect(find.text('Moved early.'), findsOneWidget);
      expect(
        inPane(const Key('journal-detail-pane'), desktopToday),
        findsOneWidget,
      );
      expect(find.byKey(const Key('journal-private-cover')), findsNothing);

      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();
      expect(find.text('Make Public'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();
      expect(find.text('Make Public'), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-private')));
      await tester.pumpAndSettle();
      expect(find.text('Quiet thought'), findsNothing);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates.last.private, isFalse);
      expect(repository.updates.last.subject, 'Quiet thought');
      expect(
        inPane(const Key('journal-detail-pane'), 'Quiet thought'),
        findsOneWidget,
      );
      expect(find.text('Line one\nstill one.'), findsOneWidget);
      expect(find.text('Line two.'), findsOneWidget);
      expect(
        inPane(const Key('journal-detail-pane'), desktopPrivateWhen),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('journal-entry-last-week')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('journal-edit')), findsNothing);
      expect(find.text('Make Private'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-privacy')));
      await tester.pumpAndSettle();

      expect(repository.updates.last.private, isTrue);
      expect(repository.updates.last.subject, 'Long call');
      expect(
        inPane(const Key('journal-detail-pane'), desktopPastWhen),
        findsOneWidget,
      );
      expect(
        inPane(const Key('journal-detail-pane'), 'Long call'),
        findsNothing,
      );
      expect(find.byKey(const Key('journal-private-cover')), findsOneWidget);
    },
  );

  for (final desktop in [false, true]) {
    testWidgets(
      'Given a ${desktop ? 'desktop' : 'phone'} entry, when the privacy update fails, then the snackbar shows and the writing stays',
      (tester) async {
        final repository = FakeJournalEntryRepository(
          entries: [
            _entry(
              id: 'today',
              subject: 'Early run',
              mood: 4,
              text: 'Moved early.',
              localDateTime: '2026-11-14T08:02:00',
            ),
          ],
        )..updateError = Exception('offline');
        await _pumpJournalScreen(
          tester,
          size: desktop ? _desktop : _phone,
          repository: repository,
          clock: () => noon,
        );
        if (!desktop) {
          await tester.tap(find.byKey(const Key('journal-entry-today')));
          await tester.pumpAndSettle();
        }

        await tester.tap(find.byKey(const Key('journal-privacy')));
        await tester.pumpAndSettle();

        expect(repository.updates, [
          (subject: 'Early run', mood: 4, text: 'Moved early.', private: true),
        ]);
        expect(find.text('The entry could not be updated.'), findsOneWidget);
        expect(
          tester.widget<SnackBar>(find.byType(SnackBar)).behavior,
          SnackBarBehavior.floating,
        );
        final writing = desktop
            ? find.byKey(const Key('journal-detail-pane'))
            : find.byKey(const Key('journal-entry-screen'));
        expect(
          find.descendant(of: writing, matching: find.text('Early run')),
          findsOneWidget,
        );
        expect(
          find.descendant(of: writing, matching: find.text('Moved early.')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('journal-private-cover')), findsNothing);
        expect(find.text('Make Private'), findsOneWidget);
      },
    );
  }

  for (final desktop in [false, true]) {
    testWidgets(
      'Given a ${desktop ? 'desktop' : 'phone'} privacy update in flight, when the button is tapped again, then update runs once',
      (tester) async {
        final gate = Completer<void>();
        final repository = FakeJournalEntryRepository(
          entries: [
            _entry(
              id: 'today',
              subject: 'Early run',
              mood: 4,
              text: 'Moved early.',
              localDateTime: '2026-11-14T08:02:00',
            ),
          ],
        )..holdUpdate = gate;
        await _pumpJournalScreen(
          tester,
          size: desktop ? _desktop : _phone,
          repository: repository,
          clock: () => noon,
        );
        if (!desktop) {
          await tester.tap(find.byKey(const Key('journal-entry-today')));
          await tester.pumpAndSettle();
        }
        final privacy = find.byKey(const Key('journal-privacy'));

        await tester.tap(privacy);
        await tester.pump();
        expect(repository.updates, hasLength(1));
        expect(tester.widget<ButtonStyleButton>(privacy).onPressed, isNull);

        await tester.tap(privacy);
        await tester.pump();
        expect(repository.updates, hasLength(1));

        gate.complete();
        await tester.pumpAndSettle();

        expect(repository.updates, [
          (subject: 'Early run', mood: 4, text: 'Moved early.', private: true),
        ]);
        expect(tester.widget<ButtonStyleButton>(privacy).onPressed, isNotNull);
        expect(find.text('Make Public'), findsOneWidget);
      },
    );
  }

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} journal, when an entry is open, then the privacy button uses primary',
      (tester) async {
        final repository = FakeJournalEntryRepository(
          entries: [
            _entry(
              id: 'today',
              subject: 'Early run',
              mood: 4,
              text: 'Moved early.',
              localDateTime: '2026-11-14T08:02:00',
            ),
          ],
        );
        final scheme = theme.colorScheme;
        await _pumpJournalScreen(
          tester,
          size: _phone,
          theme: theme,
          repository: repository,
          clock: () => noon,
        );
        await tester.tap(find.byKey(const Key('journal-entry-today')));
        await tester.pumpAndSettle();

        final outlined = tester.widget<OutlinedButton>(
          find.byKey(const Key('journal-privacy')),
        );
        expect(outlined.style?.foregroundColor?.resolve({}), scheme.primary);
        expect(outlined.style?.side?.resolve({})?.color, scheme.outline);
      },
    );

    testWidgets(
      'Given a ${theme.brightness.name} desktop entry, when it is shown, then Make Private uses primary',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _desktop,
          theme: theme,
          repository: FakeJournalEntryRepository(
            entries: [
              _entry(
                id: 'today',
                subject: 'Early run',
                mood: 4,
                text: 'Moved early.',
                localDateTime: '2026-11-14T08:02:00',
              ),
            ],
          ),
          clock: () => noon,
        );
        final textButton = tester.widget<TextButton>(
          find.byKey(const Key('journal-privacy')),
        );
        expect(
          textButton.style?.foregroundColor?.resolve({}),
          theme.colorScheme.primary,
        );
      },
    );
  }

  testWidgets(
    'Given a new phone entry, when Private is saved on and later turned off, then the row starts covered and the edit shows the subject',
    (tester) async {
      const subject = 'Morning note';
      const text = 'Kept it.';
      final saved = JournalEntry.create(
        id: 'entry-1',
        subject: subject,
        mood: 4,
        text: text,
        private: true,
        now: DateTime.utc(2026, 11, 24, 18),
      );
      final when = journalDetailWhen(saved, includeYear: false);
      final repository = await _pumpJournalScreen(
        tester,
        size: _phone,
        clock: () => DateTime.utc(2026, 11, 24, 20),
      );
      await tester.tap(find.text(_emptyAction));
      await tester.pumpAndSettle();
      await _enterEntry(tester, subject: subject, text: text, mood: 4);
      await tester.tap(find.byType(Switch));
      await tester.pump();

      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(repository.saves, [
        (subject: subject, mood: 4, text: text, private: true),
      ]);
      expect(find.text(_emptyTitle), findsNothing);
      expect(find.text(subject), findsNothing);
      expect(find.text('Private entry'), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-entry-entry-1')));
      await tester.pumpAndSettle();

      _expectPrivateCover(
        tester,
        scope: find.byKey(const Key('journal-entry-screen')),
        desktop: false,
        scheme: AppTheme.light.colorScheme,
      );
      expect(find.text(when), findsOneWidget);
      expect(find.text(subject), findsNothing);
      expect(find.text(text), findsNothing);

      await tester.tap(find.byKey(const Key('journal-show-content')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-edit')));
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.tap(find.byKey(_saveKey));
      await tester.pumpAndSettle();

      expect(repository.updates, [
        (subject: subject, mood: 4, text: text, private: false),
      ]);
      expect(find.text(subject), findsOneWidget);
      expect(find.text(text), findsOneWidget);
      expect(find.text(when), findsOneWidget);
      expect(find.byKey(const Key('journal-private-cover')), findsNothing);
    },
  );

  testWidgets(
    'Given prompts from the journal screen, when I\'m Stuck is tapped in a new entry and in an edit, then each editor shows one of those prompts',
    (tester) async {
      const prompts = ['Alpha prompt', 'Beta prompt'];
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'today',
            subject: 'Early run',
            mood: 4,
            text: 'Moved early.',
            localDateTime: '2026-11-14T08:02:00',
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        prompts: FakePromptRepository(prompts: prompts),
        clock: () => noon,
      );

      await tester.tap(find.byKey(const Key('journal-write')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-stuck')));
      await tester.pumpAndSettle();
      expect(
        prompts,
        contains(
          tester
              .widget<Text>(find.byKey(const Key('journal-prompt-text')))
              .data,
        ),
      );

      await tester.tap(find.byKey(const Key('journal-close')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-entry-today')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-edit')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-stuck')));
      await tester.pumpAndSettle();
      expect(
        prompts,
        contains(
          tester
              .widget<Text>(find.byKey(const Key('journal-prompt-text')))
              .data,
        ),
      );
    },
  );

  testWidgets(
    'Given a phone journal with an unmet daily goal, when the screen builds, then the pill is unchecked and the tabs are Entries and Goal',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );

      final pill = find.byKey(const Key('journal-goal-pill'));
      expect(pill, findsOneWidget);
      expect(
        find.descendant(of: pill, matching: find.text('0 of 1 today')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: pill,
          matching: find.byIcon(Icons.radio_button_unchecked),
        ),
        findsOneWidget,
      );
      _expectTextRole(
        tester,
        find.descendant(of: pill, matching: find.text('0 of 1 today')),
        Theme.of(tester.element(pill)).textTheme.labelLarge,
      );
      expect(find.text('Entries'), findsOneWidget);
      expect(find.text('Mood'), findsOneWidget);
      expect(find.text('Goal'), findsOneWidget);
      expect(find.text('Journaling Goal'), findsNothing);
      expect(find.text('Mood Trend'), findsNothing);
      expect(find.text(_emptyTitle), findsOneWidget);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets(
      'Given a ${theme.brightness.name} desktop journal, when each tab is selected, then the tab bar spans the content width and the tabs stay left-justified',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: _desktop,
          theme: theme,
          repository: _seededJournal(),
          goal: _dayGoal(),
          clock: () => _goalNow,
        );

        _expectDesktopJournalTabBar(
          tester,
          selectedTab: const Key('journal-tab-entries'),
        );

        await tester.tap(find.byKey(const Key('journal-tab-mood')));
        await tester.pumpAndSettle();
        _expectDesktopJournalTabBar(
          tester,
          selectedTab: const Key('journal-tab-mood'),
        );

        await tester.tap(find.byKey(const Key('journal-tab-goal')));
        await tester.pumpAndSettle();
        _expectDesktopJournalTabBar(
          tester,
          selectedTab: const Key('journal-tab-goal'),
        );
      },
    );
  }

  testWidgets(
    'Given a phone journal, when the screen builds, then the tabs still share the bar equally',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
      );

      expect(find.text('Entries'), findsOneWidget);
      expect(find.text('Mood'), findsOneWidget);
      expect(find.text('Goal'), findsOneWidget);

      final bar = tester.getRect(find.byKey(const Key('journal-tabs')));
      final entries = tester.getSize(
        find.byKey(const Key('journal-tab-entries')),
      );
      final mood = tester.getSize(find.byKey(const Key('journal-tab-mood')));
      final goal = tester.getSize(find.byKey(const Key('journal-tab-goal')));
      expect(bar.width, tester.getSize(find.byType(JournalScreen)).width);
      expect(entries.width, mood.width);
      expect(mood.width, goal.width);
      expect(entries.width + mood.width + goal.width, bar.width);
    },
  );

  testWidgets(
    'Given a desktop journal with a met daily goal, when the screen builds, then the pill is checked and the tabs are Entries and Journaling Goal',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );

      final pill = find.byKey(const Key('journal-goal-pill'));
      expect(pill, findsOneWidget);
      expect(
        find.descendant(of: pill, matching: find.text('1 of 1 today')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: pill, matching: find.byIcon(Icons.check_circle)),
        findsOneWidget,
      );
      final colors = Theme.of(tester.element(pill)).extension<AppColors>()!;
      final label = tester.widget<Text>(
        find.descendant(of: pill, matching: find.text('1 of 1 today')),
      );
      expect(label.style?.color, colors.success);
      expect(find.text('Entries'), findsOneWidget);
      expect(find.text('Mood Trend'), findsOneWidget);
      expect(find.text('Journaling Goal'), findsOneWidget);
      expect(find.text('Goal'), findsNothing);
      expect(find.text('Mood'), findsNothing);
      expect(find.text('Early run'), findsWidgets);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  testWidgets(
    'Given a seeded journal on phone, when the Mood tab is selected, then the mood trend chart appears',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        clock: () => _goalNow,
      );

      await tester.tap(find.byKey(const Key('journal-tab-mood')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
    },
  );

  testWidgets(
    'Given a seeded journal on desktop, when the Mood Trend tab is selected, then the mood trend chart appears',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        clock: () => _goalNow,
      );

      await tester.tap(find.byKey(const Key('journal-tab-mood')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('mood-trend-chart')), findsOneWidget);
    },
  );

  testWidgets(
    'Given a weekly goal with three entries this week, when the journal builds, then the pill matches the dashboard count and unit',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 4,
        period: 'week',
        startDate: '2026-11-01',
      );
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'fri',
            subject: 'Friday',
            mood: 3,
            text: 'Friday note.',
            localDateTime: '2026-11-13T21:40:00',
          ),
          _entry(
            id: 'thu',
            subject: 'Thursday',
            mood: 5,
            text: 'Thursday note.',
            localDateTime: '2026-11-12T10:00:00',
          ),
          _entry(
            id: 'tue',
            subject: 'Tuesday',
            mood: 2,
            text: 'Tuesday note.',
            localDateTime: '2026-11-10T09:00:00',
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        goal: goal,
        clock: () => _goalNow,
      );

      expect(find.text('3 of 4 this week'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_unchecked), findsOneWidget);
    },
  );

  for (final desktop in [false, true]) {
    final form = desktop ? 'desktop' : 'phone';
    final size = desktop ? _desktop : _phone;
    final goalLabel = desktop ? 'Journaling Goal' : 'Goal';
    final moodLabel = desktop ? 'Mood Trend' : 'Mood';

    testWidgets(
      'Given the $form journal pill, when it is tapped, then the Goal tab reports selected',
      (tester) async {
        final handle = tester.ensureSemantics();
        await _pumpJournalScreen(
          tester,
          size: size,
          repository: _seededJournal(),
          goal: _dayGoal(),
          clock: () => _goalNow,
        );

        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-entries'),
          label: 'Entries',
          selected: Tristate.isTrue,
        );
        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-mood'),
          label: moodLabel,
          selected: Tristate.isFalse,
        );
        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-goal'),
          label: goalLabel,
          selected: Tristate.isFalse,
        );

        await tester.tap(find.byKey(const Key('journal-goal-pill')));
        await tester.pumpAndSettle();

        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-goal'),
          label: goalLabel,
          selected: Tristate.isTrue,
        );
        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-entries'),
          label: 'Entries',
          selected: Tristate.isFalse,
        );
        _expectJournalTab(
          tester,
          tabKey: const Key('journal-tab-mood'),
          label: moodLabel,
          selected: Tristate.isFalse,
        );

        handle.dispose();
      },
    );
  }

  testWidgets(
    'Given the phone journal pill, when it is tapped, then the Goal tab is selected and Entries returns the list',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );

      expect(find.text('Early run'), findsOneWidget);
      await tester.tap(find.byKey(const Key('journal-goal-pill')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-goal-page')), findsOneWidget);
      expect(find.text('Early run'), findsNothing);
      expect(find.byKey(const Key('journal-list')), findsNothing);

      await tester.tap(find.byKey(const Key('journal-tab-entries')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-goal-page')), findsNothing);
      expect(find.text('Early run'), findsOneWidget);
      expect(find.byKey(const Key('journal-list')), findsOneWidget);
    },
  );

  testWidgets(
    'Given the desktop journal pill, when it is tapped, then the Journaling Goal tab is selected and Entries still lists entries',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );

      await tester.tap(find.byKey(const Key('journal-goal-pill')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-goal-page')), findsOneWidget);
      expect(find.byKey(const Key('journal-list')), findsNothing);
      expect(find.byKey(_writeKey), findsOneWidget);

      await tester.tap(find.byKey(const Key('journal-tab-entries')));
      await tester.pumpAndSettle();

      expect(find.text('Early run'), findsWidgets);
      expect(find.byKey(const Key('journal-list')), findsOneWidget);
    },
  );

  testWidgets(
    'Given no journaling goal, when the journal builds, then the pill is hidden and the tabs still show',
    (tester) async {
      await _pumpJournalScreen(tester, size: _phone, clock: () => _goalNow);

      expect(find.byKey(const Key('journal-goal-pill')), findsNothing);
      expect(find.text('Entries'), findsOneWidget);
      expect(find.text('Goal'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a failed journaling goal, when the journal builds, then the pill is hidden',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        goal: _dayGoal(),
        goalFailed: true,
        clock: () => _goalNow,
      );

      expect(find.byKey(const Key('journal-goal-pill')), findsNothing);
      expect(find.text('Journaling Goal'), findsOneWidget);
      expect(find.byKey(_writeKey), findsOneWidget);
    },
  );

  for (final desktop in [false, true]) {
    final form = desktop ? 'desktop' : 'phone';
    final size = desktop ? _desktop : _phone;

    testWidgets(
      'Given a failed journaling goal, when the $form Goal tab is opened, then the failure snackbar is shown',
      (tester) async {
        await _pumpJournalScreen(
          tester,
          size: size,
          goal: _dayGoal(),
          goalFailed: true,
          clock: () => _goalNow,
        );

        expect(find.text(_goalFailed), findsOneWidget);
        expect(find.byKey(const Key('journal-goal-pill')), findsNothing);

        await tester.tap(find.byKey(const Key('journal-tab-goal')));
        await tester.pumpAndSettle();

        expect(find.text(_goalFailed), findsOneWidget);
        expect(find.byKey(const Key('journal-goal-page')), findsNothing);
        expect(find.byKey(const Key('journal-goal-loading')), findsNothing);
        expect(find.text('History'), findsNothing);
      },
    );
  }

  testWidgets(
    'Given a phone journal with no entry today, when the Goal tab is opened, then the current goal, streaks, and in-progress history show',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-goal-page')), findsOneWidget);
      expect(find.text('Once per day'), findsOneWidget);
      _expectTextRole(
        tester,
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('Once per day'),
        ),
        Theme.of(tester.element(find.byKey(const Key('journal-goal-current'))))
            .textTheme
            .titleLarge,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('0 of 1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('Today'),
        ),
        findsOneWidget,
      );
      expect(find.text('0 days'), findsNWidgets(2));
      expect(find.byKey(const Key('journal-goal-today')), findsNothing);
      expect(find.byKey(const Key('journal-goal-mood')), findsNothing);
      expect(find.text('Today, Nov 14'), findsOneWidget);
      expect(find.text('In progress'), findsOneWidget);
      expect(find.text('Change goal'), findsOneWidget);
      expect(find.text('Show older periods'), findsNothing);
    },
  );

  testWidgets(
    'Given a phone journal with an entry today, when the Goal tab is opened, then Today, latest mood, and met history show',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-goal-today')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('Today'),
        ),
        findsWidgets,
      );
      expect(find.text('1 of 1'), findsWidgets);
      expect(
        tester
            .widget<MoodSwatch>(find.byKey(const Key('journal-goal-mood')))
            .mood,
        4,
      );
      expect(find.text('Met · in progress'), findsOneWidget);
      expect(find.text('1 day'), findsNWidgets(2));
    },
  );

  testWidgets(
    'Given a weekly goal, when the phone Goal tab is opened, then progress is labeled this week',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 4,
        period: 'week',
        startDate: '2026-11-01',
      );
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'fri',
            subject: 'Friday',
            mood: 3,
            text: 'Friday note.',
            localDateTime: '2026-11-13T21:40:00',
          ),
          _entry(
            id: 'thu',
            subject: 'Thursday',
            mood: 5,
            text: 'Thursday note.',
            localDateTime: '2026-11-12T10:00:00',
          ),
          _entry(
            id: 'tue',
            subject: 'Tuesday',
            mood: 2,
            text: 'Tuesday note.',
            localDateTime: '2026-11-10T09:00:00',
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        goal: goal,
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.text('4 times per week'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('3 of 4'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('This week'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('Today'),
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Given a desktop journal with an entry today, when the Journaling Goal tab is opened, then the current goal card shows streaks and latest mood',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.text('Current goal'), findsOneWidget);
      expect(find.text('Once per day'), findsOneWidget);
      _expectTextRole(
        tester,
        find.descendant(
          of: find.byKey(const Key('journal-goal-current')),
          matching: find.text('Once per day'),
        ),
        Theme.of(tester.element(find.byKey(const Key('journal-goal-current'))))
            .textTheme
            .titleLarge,
      );
      expect(find.text('today'), findsWidgets);
      expect(find.text('Current streak'), findsOneWidget);
      expect(find.text('Longest streak'), findsOneWidget);
      expect(find.text('Latest mood'), findsOneWidget);
      expect(find.byKey(const Key('journal-goal-today')), findsOneWidget);
      expect(
        tester
            .widget<MoodSwatch>(find.byKey(const Key('journal-goal-mood')))
            .mood,
        4,
      );
      expect(find.text('Change goal'), findsOneWidget);
    },
  );

  testWidgets(
    'Given daily history with a missed day, when the Goal tab is opened, then rows are newest first',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-12',
      );
      final repository = FakeJournalEntryRepository(
        entries: [
          _entry(
            id: 'today',
            subject: 'Today note',
            mood: 4,
            text: 'Today.',
            localDateTime: '2026-11-14T08:00:00',
          ),
          _entry(
            id: 'wed',
            subject: 'Wednesday note',
            mood: 3,
            text: 'Wednesday.',
            localDateTime: '2026-11-12T09:00:00',
          ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        goal: goal,
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Text>(
          find.descendant(
            of: find.byKey(const Key('journal-history-0')),
            matching: find.text('Today, Nov 14'),
          ),
        ),
        isNotNull,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-history-1')),
          matching: find.text('Fri, Nov 13'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-history-1')),
          matching: find.text('Missed'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('journal-history-2')),
          matching: find.text('Thu, Nov 12'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given 29 daily periods, when Show older periods is tapped, then history grows by 14 rows and the control hides at the end',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-16',
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: goal,
        clock: () => DateTime(2026, 12, 14, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-history-13')), findsOneWidget);
      expect(find.byKey(const Key('journal-history-14')), findsNothing);
      expect(find.text('Today, Dec 14'), findsOneWidget);
      expect(find.text('Tue, Dec 1'), findsOneWidget);
      expect(find.text('Mon, Nov 16'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-goal-show-older')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-goal-show-older')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-history-27')), findsOneWidget);
      expect(find.byKey(const Key('journal-history-28')), findsNothing);
      expect(find.text('Mon, Nov 30'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-goal-show-older')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-goal-show-older')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Mon, Nov 16'),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('journal-history-28')), findsOneWidget);
      expect(find.text('Mon, Nov 16'), findsOneWidget);
      expect(find.text('Show older periods'), findsNothing);
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final desktop in [false, true]) {
      final form = desktop ? 'desktop' : 'phone';
      final size = desktop ? _desktop : _phone;
      final goalTab = desktop ? 'Journaling Goal' : 'Goal';

      testWidgets(
        'Given a ${theme.brightness.name} $form journal, when the pill, tabs, and goal page are shown, then they use the scheme colors',
        (tester) async {
          await _pumpJournalScreen(
            tester,
            size: size,
            theme: theme,
            repository: _seededJournal(),
            goal: _dayGoal(),
            clock: () => _goalNow,
          );

          final scheme = theme.colorScheme;
          final colors = theme.extension<AppColors>()!;
          final pill = find.byKey(const Key('journal-goal-pill'));
          expect(pill, findsOneWidget);
          expect(
            find.descendant(of: pill, matching: find.text('1 of 1 today')),
            findsOneWidget,
          );
          expect(
            tester
                .widget<Text>(
                  find.descendant(
                    of: pill,
                    matching: find.text('1 of 1 today'),
                  ),
                )
                .style
                ?.color,
            colors.success,
          );
          expect(find.text('Entries'), findsOneWidget);
          expect(find.text(goalTab), findsOneWidget);

          await tester.tap(find.byKey(const Key('journal-tab-goal')));
          await tester.pumpAndSettle();

          expect(find.byKey(const Key('journal-goal-page')), findsOneWidget);
          final current = tester.widget<DecoratedBox>(
            find.byKey(const Key('journal-goal-current')),
          );
          final currentDecoration = current.decoration as BoxDecoration;
          expect(currentDecoration.color, scheme.surface);
          expect(
            currentDecoration.border,
            Border.all(
              color: scheme.outlineVariant,
              width: theme.extension<AppMetrics>()!.borderWidth,
            ),
          );
          expect(
            tester.widget<Text>(find.text('Once per day')).style?.color,
            scheme.onSurface,
          );
          final history = tester.widget<DecoratedBox>(
            find.byKey(const Key('journal-goal-history')),
          );
          expect((history.decoration as BoxDecoration).color, scheme.surface);
        },
      );
    }
  }

  testWidgets(
    'Given no journaling goal yet, when the Goal tab is opened, then the loading indicator is shown',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        clock: () => _goalNow,
        settle: false,
      );
      await tester.pump();

      expect(find.byKey(const Key('journal-goal-pill')), findsNothing);
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pump();

      expect(find.byKey(const Key('journal-goal-loading')), findsOneWidget);
      expect(find.byKey(const Key('journal-goal-page')), findsNothing);
      expect(find.text(_goalFailed), findsNothing);
    },
  );

  testWidgets(
    'Given 29 daily periods, when Show older periods is tapped on desktop, then history grows by 14 rows and the control hides at the end',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-16',
      );
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        goal: goal,
        clock: () => DateTime(2026, 12, 14, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-history-13')), findsOneWidget);
      expect(find.byKey(const Key('journal-history-14')), findsNothing);
      expect(find.text('Today, Dec 14'), findsOneWidget);
      expect(find.text('Tue, Dec 1'), findsOneWidget);
      expect(find.text('Mon, Nov 16'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-goal-show-older')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-goal-show-older')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('journal-history-27')), findsOneWidget);
      expect(find.byKey(const Key('journal-history-28')), findsNothing);
      expect(find.text('Mon, Nov 30'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('journal-goal-show-older')),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(find.byKey(const Key('journal-goal-show-older')));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Mon, Nov 16'),
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('journal-goal-page')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.byKey(const Key('journal-history-28')), findsOneWidget);
      expect(find.text('Mon, Nov 16'), findsOneWidget);
      expect(find.text('Show older periods'), findsNothing);
    },
  );

  testWidgets(
    'Given a monthly-to-daily change, when the phone Goal tab is opened, then the marker and interrupted row show',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-01',
        changes: [
          {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
          {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-15'},
        ],
      );
      final repository = FakeJournalEntryRepository(
        entries: [
          for (var day = 1; day <= 12; day++)
            _entry(
              id: 'nov-$day',
              subject: 'Day $day',
              mood: 3,
              text: 'Note $day.',
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
            ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        goal: goal,
        clock: () => DateTime(2026, 11, 15, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(
        find.text('Goal changed to once per day on Nov 15'),
        findsOneWidget,
      );
      expect(find.text('Nov 1 – 14 (20 per month)'), findsOneWidget);
      expect(find.text('Interrupted by change'), findsOneWidget);
      expect(find.text('12 entries'), findsOneWidget);
      expect(find.byIcon(Icons.swap_vert), findsOneWidget);
      expect(find.byIcon(Icons.content_cut), findsOneWidget);
      expect(find.text('Change goal'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a monthly-to-daily change, when the desktop Goal tab is opened, then the interrupted row uses desktop copy',
    (tester) async {
      final goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-01',
        changes: [
          {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
          {'count': 1, 'period': 'day', 'effectiveDate': '2026-11-15'},
        ],
      );
      final repository = FakeJournalEntryRepository(
        entries: [
          for (var day = 1; day <= 12; day++)
            _entry(
              id: 'nov-$day',
              subject: 'Day $day',
              mood: 3,
              text: 'Note $day.',
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
            ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: repository,
        goal: goal,
        clock: () => DateTime(2026, 11, 15, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(
        find.text('Goal changed to once per day on Nov 15'),
        findsOneWidget,
      );
      expect(find.text('Nov 1 – Nov 14 (20 per month)'), findsOneWidget);
      expect(
        find.text('Interrupted by change · neither met nor missed'),
        findsOneWidget,
      );
      expect(find.text('12 entries'), findsOneWidget);
      expect(find.text('Change goal'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a desktop width just above the layout minimum, when the Goal tab is opened, then the goal page stacks',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktopStacked,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final current = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final history = tester.getRect(
        find.byKey(const Key('journal-goal-history')),
      );
      expect(history.top, greaterThanOrEqualTo(current.bottom));
      expect(history.left, current.left);
    },
  );

  testWidgets(
    'Given a desktop width wide enough for two columns, when the Goal tab is opened, then current goal and history sit side by side',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final current = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final change = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      final history = tester.getRect(
        find.byKey(const Key('journal-goal-history')),
      );
      expect(history.left, greaterThanOrEqualTo(current.right));
      expect(history.top, current.top);
      final currentWidth = current.width;
      final currentLeft = current.left;
      final changeWidth = change.width;
      final historyWidth = history.width;

      await _pumpJournalScreen(
        tester,
        size: _desktopWide,
        repository: _seededJournal(),
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final wideCurrent = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final wideChange = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      final wideHistory = tester.getRect(
        find.byKey(const Key('journal-goal-history')),
      );
      expect(wideCurrent.width, currentWidth);
      expect(wideChange.width, changeWidth);
      expect(wideCurrent.left, currentLeft);
      expect(wideHistory.width, greaterThan(historyWidth));
      expect(wideHistory.right, _desktopWide.width - 28);
      expect(wideHistory.left, greaterThanOrEqualTo(wideCurrent.right));
      expect(wideHistory.top, wideCurrent.top);
    },
  );

  testWidgets(
    'Given the phone Goal tab, when it opens, then current goal, change goal, and history keep the stacked 16px side padding',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final current = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final change = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      final history = tester.getRect(
        find.byKey(const Key('journal-goal-history')),
      );
      expect(change.left, current.left);
      expect(history.left, current.left);
      expect(current.left, 16);
      expect(current.right, _phone.width - 16);
      expect(change.right, _phone.width - 16);
      expect(history.right, _phone.width - 16);
    },
  );

  testWidgets(
    'Given the phone Goal tab, when it opens, then the change form starts on the saved setting with preview hidden',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      expect(find.text('Change goal'), findsOneWidget);
      expect(find.text('Times'), findsOneWidget);
      expect(find.text('Day'), findsOneWidget);
      expect(find.text('Week'), findsOneWidget);
      expect(find.text('Month'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('journal-goal-times')))
            .controller
            ?.text,
        '1',
      );
      expect(find.byKey(const Key('journal-goal-preview')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('journal-goal-save-change')),
            )
            .onPressed,
        isNull,
      );
      expect(find.text('Add Goal'), findsNothing);
      expect(find.text('Archive goal'), findsNothing);
      expect(find.text('Delete'), findsNothing);
      final times = tester.getRect(find.byKey(const Key('journal-goal-times')));
      final period = tester.getRect(
        find.byKey(const Key('journal-goal-period')),
      );
      final change = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      expect(period.left, greaterThan(times.right));
      expect(period.right, closeTo(change.right - 20, 1));
    },
  );

  testWidgets(
    'Given an invalid count, when the form is edited, then preview stays hidden and Save change stays disabled',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '0');
      await tester.pump();
      await tester.tap(find.text('Month'));
      await tester.pump();

      expect(find.byKey(const Key('journal-goal-preview')), findsNothing);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const Key('journal-goal-save-change')),
            )
            .onPressed,
        isNull,
      );
    },
  );

  testWidgets(
    'Given the mock-up daily-to-monthly change, when the phone form is filled, then the phone preview appears and Reset restores the form',
    (tester) async {
      final repository = FakeJournalEntryRepository(
        entries: [
          for (var day = 3; day <= 14; day++)
            _entry(
              id: 'nov-$day',
              subject: 'Day $day',
              mood: 3,
              text: 'Note $day.',
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
            ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _phone,
        repository: repository,
        goal: JournalingGoal.parse(
          count: 1,
          period: 'day',
          startDate: '2026-11-01',
        ),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();

      expect(
        find.text(
          'Takes effect today. November will be judged against 20 per month, counting the 12 entries since Nov 1. Daily results through Nov 13 stay in history.',
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('journal-goal-reset')));
      await tester.pump();

      expect(find.byKey(const Key('journal-goal-preview')), findsNothing);
      expect(
        tester
            .widget<TextField>(find.byKey(const Key('journal-goal-times')))
            .controller
            ?.text,
        '1',
      );
    },
  );

  testWidgets(
    'Given the mock-up daily-to-monthly change, when the desktop form is filled, then the desktop preview appears',
    (tester) async {
      final repository = FakeJournalEntryRepository(
        entries: [
          for (var day = 3; day <= 14; day++)
            _entry(
              id: 'nov-$day',
              subject: 'Day $day',
              mood: 3,
              text: 'Note $day.',
              localDateTime:
                  '2026-11-${day.toString().padLeft(2, '0')}T12:00:00',
            ),
        ],
      );
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        repository: repository,
        goal: JournalingGoal.parse(
          count: 1,
          period: 'day',
          startDate: '2026-11-01',
        ),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();

      expect(
        find.text(
          'Takes effect today. November will be judged against 20 per month, and the 12 entries you\'ve made since Nov 1 count toward it. Daily results through Nov 13 stay in your history.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a monthly goal changed to weekly on Nov 11, when weekly-to-daily is previewed on Nov 12, then the interrupted range starts on the change day',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: JournalingGoal.parse(
          count: 3,
          period: 'week',
          startDate: '2026-11-01',
          changes: [
            {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
            {'count': 3, 'period': 'week', 'effectiveDate': '2026-11-11'},
          ],
        ),
        clock: () => DateTime(2026, 11, 12, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Day'));
      await tester.pump();

      expect(
        find.text(
          'Takes effect today. Today will be judged against 3 per day, counting entries from Nov 12. Nov 11 stays in history as interrupted.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a weekly setting that starts Dec 2, when weekly-to-monthly is previewed that day, then Nov 29–30 is not leftover',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: JournalingGoal.parse(
          count: 3,
          period: 'week',
          startDate: '2026-11-01',
          changes: [
            {'count': 20, 'period': 'month', 'effectiveDate': '2026-11-01'},
            {'count': 3, 'period': 'week', 'effectiveDate': '2026-12-02'},
          ],
        ),
        clock: () => DateTime(2026, 12, 2, 12),
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '8');
      await tester.tap(find.text('Month'));
      await tester.pump();

      expect(
        find.text(
          'Takes effect today. December will be judged against 8 per month, counting the 0 entries since Dec 1. Weekly results through Dec 1 stay in history.',
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a valid new setting, when Save change succeeds, then history shows the new marker',
    (tester) async {
      var goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-01',
      );
      final goals = FakeGoalRepository(clock: () => _goalNow)..savedGoal = goal;
      await tester.pumpWidget(const SizedBox.shrink());
      setLogicalViewportSize(tester, _phone);
      await tester.pumpWidget(
        TestAppServices(
          authService: _FakeAuthService(),
          goals: goals,
          child: MaterialApp(
            theme: AppTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) {
                return JournalScreen(
                  goal: goal,
                  clock: () => _goalNow,
                  onGoalChanged: (saved) => setState(() => goal = saved),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('journal-goal-save-change')));
      await tester.pumpAndSettle();

      expect(find.text('20 times per month'), findsOneWidget);
      expect(
        find.text('Goal changed to 20 times per month on Nov 14'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Given a save already made today, when another setting is saved the same day, then history keeps one marker',
    (tester) async {
      var goal = JournalingGoal.parse(
        count: 1,
        period: 'day',
        startDate: '2026-11-01',
      );
      final goals = FakeGoalRepository(clock: () => _goalNow)..savedGoal = goal;
      setLogicalViewportSize(tester, _phone);
      await tester.pumpWidget(
        TestAppServices(
          authService: _FakeAuthService(),
          goals: goals,
          child: MaterialApp(
            theme: AppTheme.light,
            home: StatefulBuilder(
              builder: (context, setState) {
                return JournalScreen(
                  goal: goal,
                  clock: () => _goalNow,
                  onGoalChanged: (saved) => setState(() => goal = saved),
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('journal-goal-save-change')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '3');
      await tester.tap(find.text('Week'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('journal-goal-save-change')));
      await tester.pumpAndSettle();

      expect(find.text('3 times per week'), findsOneWidget);
      expect(
        find.text('Goal changed to 3 times per week on Nov 14'),
        findsOneWidget,
      );
      expect(
        find.text('Goal changed to 20 times per month on Nov 14'),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Given a failed save, when Save change is tapped, then the previous goal stays and the snackbar is shown',
    (tester) async {
      final goals = FakeGoalRepository(clock: () => _goalNow)
        ..savedGoal = _dayGoal()
        ..saveShouldFail = true;
      await _pumpJournalScreen(
        tester,
        size: _phone,
        goal: _dayGoal(),
        goals: goals,
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('journal-goal-times')), '20');
      await tester.tap(find.text('Month'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('journal-goal-save-change')));
      await tester.pumpAndSettle();

      expect(find.text('Once per day'), findsOneWidget);
      expect(
        find.text('The journaling goal could not be saved.'),
        findsOneWidget,
      );
    },
  );

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    for (final desktop in [false, true]) {
      final size = desktop ? _desktop : _phone;
      testWidgets(
        'Given a ${theme == AppTheme.dark ? 'dark' : 'light'} ${desktop ? 'desktop' : 'phone'} Goal tab, when the change form is shown, then Change goal is visible',
        (tester) async {
          await _pumpJournalScreen(
            tester,
            size: size,
            theme: theme,
            goal: _dayGoal(),
            clock: () => _goalNow,
          );
          await tester.tap(find.byKey(const Key('journal-tab-goal')));
          await tester.pumpAndSettle();

          expect(find.text('Change goal'), findsOneWidget);
          expect(find.text('Save change'), findsOneWidget);
        },
      );
    }
  }

  testWidgets(
    'Given a light desktop Goal tab, when the change form is shown, then Change goal sits under the current goal',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktop,
        theme: AppTheme.light,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final current = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final change = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      expect(change.top, greaterThanOrEqualTo(current.bottom));
      expect(find.text('Change goal'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a stacked desktop Goal tab, when the change form is shown, then Change goal sits between current progress and history',
    (tester) async {
      await _pumpJournalScreen(
        tester,
        size: _desktopStacked,
        theme: AppTheme.light,
        goal: _dayGoal(),
        clock: () => _goalNow,
      );
      await tester.tap(find.byKey(const Key('journal-tab-goal')));
      await tester.pumpAndSettle();

      final current = tester.getRect(
        find.byKey(const Key('journal-goal-current')),
      );
      final change = tester.getRect(
        find.byKey(const Key('journal-goal-change')),
      );
      final history = tester.getRect(
        find.byKey(const Key('journal-goal-history')),
      );
      expect(change.top, greaterThanOrEqualTo(current.bottom));
      expect(history.top, greaterThanOrEqualTo(change.bottom));
      expect(change.left, current.left);
    },
  );
}
