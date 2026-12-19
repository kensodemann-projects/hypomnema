import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/app/app.dart';
import 'package:hypomnema/app/shell.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/auth/data/auth_service.dart';
import 'package:hypomnema/features/auth/ui/login_screen.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/fake_goal_repository.dart';
import '../helpers/fake_journal_entry_repository.dart';
import '../helpers/fake_prompt_repository.dart';
import '../helpers/viewport.dart';

const _insetPadding = FakeViewPadding(left: 9, top: 24, right: 13, bottom: 48);

const _phoneViewport = Size(kDesktopLayoutMinWidth - 200, 800);
const _desktopViewport = Size(kDesktopLayoutMinWidth + 1, 800);

Rect _insetRectFor(Size viewport) =>
    Rect.fromLTRB(9, 24, viewport.width - 13, 800 - 48);

void _applyViewInsets(WidgetTester tester) {
  tester.view.padding = _insetPadding;
  tester.view.viewPadding = _insetPadding;
  addTearDown(() {
    tester.view.padding = FakeViewPadding.zero;
    tester.view.viewPadding = FakeViewPadding.zero;
  });
}

Finder _scaffoldIn(Type scaffoldHost) {
  return find.descendant(
    of: find.byType(scaffoldHost),
    matching: find.byType(Scaffold),
  );
}

Future<void> _pumpMainApp(
  WidgetTester tester, {
  required Size size,
  required bool signedIn,
  FakeGoalRepository? goals,
}) async {
  setLogicalViewportSize(tester, size);
  _applyViewInsets(tester);
  await tester.pumpWidget(
    MainApp(
      authService: _authEmitting(signedIn),
      journalEntries: FakeJournalEntryRepository(),
      prompts: FakePromptRepository(),
      goals: goals ?? FakeGoalRepository(),
      versionLabel: 'v0.1.1',
    ),
  );
  await tester.pumpAndSettle();
}

void expectPhoneShellExists() {
  expect(find.byType(Shell), findsOneWidget);
  expect(find.byType(PhoneScaffold), findsOneWidget);
  expect(find.byType(DesktopScaffold), findsNothing);
  expect(find.byType(NavigationBar), findsOneWidget);
  expect(find.byType(NavigationRail), findsNothing);
  expect(find.byType(AppBar), findsNothing);
}

void expectPhoneShellNotExists() {
  expect(find.byType(Shell), findsNothing);
  expect(find.byType(PhoneScaffold), findsNothing);
  expect(find.byType(NavigationBar), findsNothing);
  expect(find.byType(AppBar), findsNothing);
}

void expectDesktopShellNotExists() {
  expect(find.byType(Shell), findsNothing);
  expect(find.byType(DesktopScaffold), findsNothing);
  expect(find.byType(NavigationRail), findsNothing);
}

void expectLoginFormExists() {
  expect(find.byKey(const Key('login-email')), findsOneWidget);
  expect(find.byKey(const Key('login-sign-in')), findsOneWidget);
}

void expectLoginFormNotExists() {
  expect(find.byKey(const Key('login-email')), findsNothing);
  expect(find.byKey(const Key('login-sign-in')), findsNothing);
}

class ThrowingGoalRepository implements GoalRepository {
  @override
  Future<JournalingGoal> ensureJournalingGoal() {
    throw const GoalRepositoryException();
  }

  @override
  Future<JournalingGoal> saveJournalingGoalChange({
    required int count,
    required JournalingPeriod period,
  }) {
    throw const GoalRepositoryException();
  }
}

class _FakeAuthService implements AuthService {
  final signedInController = StreamController<bool>();
  final signInCalls = <({String email, String password})>[];
  int signOutCalls = 0;

  @override
  Stream<bool> get signedIn => signedInController.stream;

  @override
  Future<void> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    signInCalls.add((email: email, password: password));
    signedInController.add(true);
  }

  @override
  Future<void> sendPasswordResetEmail({required String email}) async {}

  @override
  Future<void> signOut() async {
    signOutCalls += 1;
    signedInController.add(false);
  }
}

_FakeAuthService _authEmitting(bool signedIn) {
  final auth = _FakeAuthService();
  auth.signedInController.add(signedIn);
  return auth;
}

Finder _chromeLabel(Key chromeKey, String label) {
  return find.descendant(of: find.byKey(chromeKey), matching: find.text(label));
}

Future<_FakeAuthService> _openSignOutDialog(
  WidgetTester tester, {
  required Size size,
  required Key chromeKey,
}) async {
  final auth = _authEmitting(true);
  setLogicalViewportSize(tester, size);
  await tester.pumpWidget(
    MainApp(
      authService: auth,
      journalEntries: FakeJournalEntryRepository(),
      prompts: FakePromptRepository(),
      goals: FakeGoalRepository(),
      versionLabel: 'v0.1.1',
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(_chromeLabel(chromeKey, 'Journal'));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('shell-sign-out')));
  await tester.pumpAndSettle();
  return auth;
}

void expectMainAppTheme(WidgetTester tester, Brightness brightness) {
  final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
  expect(materialApp.themeMode, ThemeMode.system);

  final expected = switch (brightness) {
    Brightness.light => AppTheme.light,
    Brightness.dark => AppTheme.dark,
  };
  final shellTheme = Theme.of(tester.element(find.byType(Shell)));
  final materialAppTheme = switch (brightness) {
    Brightness.light => materialApp.theme!,
    Brightness.dark => materialApp.darkTheme!,
  };

  expect(shellTheme.brightness, brightness);
  expect(materialAppTheme.brightness, brightness);
  expect(shellTheme.colorScheme, expected.colorScheme);
  expect(shellTheme.scaffoldBackgroundColor, expected.scaffoldBackgroundColor);
  expect(shellTheme.extension<AppColors>(), expected.extension<AppColors>());
  expect(materialAppTheme.colorScheme, expected.colorScheme);
  expect(
    materialAppTheme.scaffoldBackgroundColor,
    expected.scaffoldBackgroundColor,
  );
  expect(
    materialAppTheme.extension<AppColors>(),
    expected.extension<AppColors>(),
  );
}

void main() {
  testWidgets(
    'Given light platform brightness, when MainApp builds, then the theme is light',
    (tester) async {
      // Given
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;

      // When
      await tester.pumpWidget(
        MainApp(
          authService: _authEmitting(true),
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: FakeGoalRepository(),
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();

      // Then
      expectPhoneShellExists();
      expectMainAppTheme(tester, Brightness.light);
      expect(find.text('v0.1.1'), findsNothing);
    },
  );

  testWidgets(
    'Given dark platform brightness, when MainApp builds, then the theme is dark',
    (tester) async {
      // Given
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );
      addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
      tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;

      // When
      await tester.pumpWidget(
        MainApp(
          authService: _authEmitting(true),
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: FakeGoalRepository(),
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();

      // Then
      expectPhoneShellExists();
      expectMainAppTheme(tester, Brightness.dark);
      expect(find.text('v0.1.1'), findsNothing);
    },
  );

  testWidgets(
    'Given the phone shell is showing, when MainApp rebuilds with the same auth service, then the shell stays',
    (tester) async {
      // Given
      final auth = _authEmitting(true);
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );
      await tester.pumpWidget(
        MainApp(
          authService: auth,
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: FakeGoalRepository(),
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();
      expectPhoneShellExists();

      // When
      await tester.pumpWidget(
        MainApp(
          authService: auth,
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: FakeGoalRepository(),
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pump();

      // Then
      expect(find.byKey(const Key('auth-gate-progress')), findsNothing);
      expectPhoneShellExists();
      expectLoginFormNotExists();
    },
  );

  testWidgets(
    'Given signedIn emits true immediately, when MainApp builds, then ensure runs once and the phone shell has no goal controls',
    (tester) async {
      // Given
      final goals = FakeGoalRepository();
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );

      // When
      await tester.pumpWidget(
        MainApp(
          authService: _authEmitting(true),
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: goals,
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();

      // Then
      expect(goals.ensureCalls, 1);
      expectPhoneShellExists();
      expect(find.text('Dashboard'), findsWidgets);
      expect(find.text('Journal'), findsWidgets);
      expect(find.text('Archive'), findsWidgets);
      expect(find.text('Add goal'), findsNothing);
      expect(find.text('Archive goal'), findsNothing);
      expect(find.text('Delete goal'), findsNothing);
    },
  );

  testWidgets(
    'Given ensure fails after a restored session, when MainApp builds, then the phone shell is still shown',
    (tester) async {
      // Given
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );

      // When
      await tester.pumpWidget(
        MainApp(
          authService: _authEmitting(true),
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: ThrowingGoalRepository(),
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();

      // Then
      expectPhoneShellExists();
    },
  );

  testWidgets(
    'Given signedIn has not emitted, when MainApp builds, then the progress indicator is shown',
    (tester) async {
      // Given
      final auth = _FakeAuthService();
      final goals = FakeGoalRepository();
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );

      // When
      await tester.pumpWidget(
        MainApp(
          authService: auth,
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: goals,
          versionLabel: 'v0.1.1',
        ),
      );

      // Then
      expect(goals.ensureCalls, 0);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        tester.widget(find.byKey(const Key('auth-gate-progress'))),
        isA<CircularProgressIndicator>(),
      );
      expectLoginFormNotExists();
      expectPhoneShellNotExists();
      expectDesktopShellNotExists();
    },
  );

  testWidgets(
    'Given signedIn emits false, when MainApp builds, then the login screen is shown',
    (tester) async {
      // Given
      final auth = _authEmitting(false);
      final goals = FakeGoalRepository();
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );

      // When
      await tester.pumpWidget(
        MainApp(
          authService: auth,
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: goals,
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();

      // Then
      expect(goals.ensureCalls, 0);
      expectLoginFormExists();
      expectPhoneShellNotExists();
      expectDesktopShellNotExists();
      expect(find.text('v0.1.1'), findsOneWidget);
    },
  );

  testWidgets(
    'Given the login screen, when email and password sign-in succeeds, then the phone shell is shown',
    (tester) async {
      // Given
      final auth = _authEmitting(false);
      final goals = FakeGoalRepository();
      setLogicalViewportSize(
        tester,
        const Size(kDesktopLayoutMinWidth - 200, 800),
      );
      await tester.pumpWidget(
        MainApp(
          authService: auth,
          journalEntries: FakeJournalEntryRepository(),
          prompts: FakePromptRepository(),
          goals: goals,
          versionLabel: 'v0.1.1',
        ),
      );
      await tester.pumpAndSettle();
      expect(goals.ensureCalls, 0);

      // When
      await tester.enterText(
        find.byKey(const Key('login-email')),
        'person@example.com',
      );
      await tester.enterText(find.byKey(const Key('login-password')), 'secret');
      await tester.pump();
      await tester.tap(find.byKey(const Key('login-sign-in')));
      await tester.pump();

      // Then
      expect(auth.signInCalls, [
        (email: 'person@example.com', password: 'secret'),
      ]);
      expect(goals.ensureCalls, 1);
      expectPhoneShellExists();
      expectLoginFormNotExists();
      expect(find.text('v0.1.1'), findsNothing);
    },
  );

  testWidgets(
    'Given the phone sign-out dialog, when Sign out is confirmed, then the login screen is shown',
    (tester) async {
      // Given
      final auth = await _openSignOutDialog(
        tester,
        size: const Size(kDesktopLayoutMinWidth - 200, 800),
        chromeKey: const Key('shell-navigation-bar'),
      );

      // When
      await tester.tap(find.byKey(const Key('confirmation-confirm')));
      await tester.pumpAndSettle();

      // Then
      expect(auth.signOutCalls, 1);
      expect(find.byType(Shell), findsNothing);
      expectLoginFormExists();
      expect(find.text('v0.1.1'), findsOneWidget);
    },
  );

  testWidgets(
    'Given the desktop sign-out dialog, when Sign out is confirmed, then the login screen is shown',
    (tester) async {
      // Given
      final auth = await _openSignOutDialog(
        tester,
        size: const Size(kDesktopLayoutMinWidth + 1, 800),
        chromeKey: const Key('shell-navigation-rail'),
      );

      // When
      await tester.tap(find.byKey(const Key('confirmation-confirm')));
      await tester.pumpAndSettle();

      // Then
      expect(auth.signOutCalls, 1);
      expect(find.byType(Shell), findsNothing);
      expectLoginFormExists();
      expect(find.text('v0.1.1'), findsOneWidget);
    },
  );

  testWidgets(
    'Given non-zero view padding and phone width, when signed in, then PhoneScaffold fills the inset',
    (tester) async {
      await _pumpMainApp(tester, size: _phoneViewport, signedIn: true);

      expect(
        tester.getRect(_scaffoldIn(PhoneScaffold)),
        _insetRectFor(_phoneViewport),
      );
    },
  );

  testWidgets(
    'Given non-zero view padding and phone width, when Journal is open, then the journal title clears the status bar once',
    (tester) async {
      await _pumpMainApp(tester, size: _phoneViewport, signedIn: true);
      await tester.tap(
        _chromeLabel(const Key('shell-navigation-bar'), 'Journal'),
      );
      await tester.pumpAndSettle();

      final titleTop = tester
          .getTopLeft(find.byKey(const Key('journal-title')))
          .dy;
      expect(titleTop, greaterThanOrEqualTo(24));
      expect(titleTop, lessThan(48));
    },
  );

  testWidgets(
    'Given non-zero view padding and desktop width, when signed in, then DesktopScaffold fills the inset',
    (tester) async {
      await _pumpMainApp(tester, size: _desktopViewport, signedIn: true);

      expect(
        tester.getRect(_scaffoldIn(DesktopScaffold)),
        _insetRectFor(_desktopViewport),
      );
    },
  );

  testWidgets(
    'Given non-zero view padding and phone width, when signed out, then the login Scaffold fills the inset',
    (tester) async {
      await _pumpMainApp(tester, size: _phoneViewport, signedIn: false);

      expect(
        tester.getRect(_scaffoldIn(LoginScreen)),
        _insetRectFor(_phoneViewport),
      );
    },
  );

  testWidgets(
    'Given non-zero view padding and desktop width, when signed out, then the login brand panel starts at the inset',
    (tester) async {
      await _pumpMainApp(tester, size: _desktopViewport, signedIn: false);

      expect(
        tester.getTopLeft(find.byKey(const Key('login-brand'))),
        const Offset(9, 24),
      );
    },
  );

  for (final platform in [TargetPlatform.android, TargetPlatform.linux]) {
    testWidgets(
      'Given non-zero view padding on $platform, when signed in at phone width, then PhoneScaffold fills the inset',
      (tester) async {
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);

        await _pumpMainApp(tester, size: _phoneViewport, signedIn: true);

        expect(
          tester.getRect(_scaffoldIn(PhoneScaffold)),
          _insetRectFor(_phoneViewport),
        );
      },
    );
  }
}
