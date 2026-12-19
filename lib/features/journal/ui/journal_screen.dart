import 'dart:async';

import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/goals/data/goal_repository.dart';
import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_view.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/domain/journal_list.dart';
import 'package:hypomnema/features/journal/ui/journal_editor.dart';
import 'package:hypomnema/features/journal/ui/journal_entry_detail.dart';
import 'package:hypomnema/features/journal/ui/journal_entry_list.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:hypomnema/shared/ui/empty_state.dart';
import 'package:hypomnema/shared/ui/form_fields.dart';
import 'package:material_ui/material_ui.dart';

const _emptyTitle = 'Start your journal';
const _emptyMessage =
    "Write about anything: how today went, something on your mind, or one good thing. If you're not sure where to start, I'm Stuck gives you a prompt.";
const _emptyAction = 'Write your first entry';
const _loadFailed = 'The entries could not be loaded.';
const _goalFailed = 'The journaling goal could not be loaded.';
const _privacyFailed = 'The entry could not be updated.';
const _todayLabel = 'Today';
const _streakLabel = 'Streak';
const _longestLabel = 'Longest';
const _currentStreakLabel = 'Current streak';
const _longestStreakLabel = 'Longest streak';
const _latestMoodLabel = 'Latest mood';
const _currentGoalLabel = 'Current goal';
const _historyLabel = 'History';
const _showOlderPeriods = 'Show older periods';
const _changeGoalLabel = 'Change goal';
const _timesLabel = 'Times';
const _perLabel = 'Per';
const _resetLabel = 'Reset';
const _saveChangeLabel = 'Save change';
const _goalSaveFailed = 'The journaling goal could not be saved.';

String _capitalizeFirstWord(String value) {
  if (value.isEmpty) {
    return value;
  }
  return '${value[0].toUpperCase()}${value.substring(1)}';
}

class JournalScreen extends StatefulWidget {
  const JournalScreen({
    required this.repository,
    required this.prompts,
    this.goal,
    this.goalFailed = false,
    this.goals,
    this.onGoalChanged,
    this.clock = _currentTime,
    super.key,
  });

  final JournalEntryRepository repository;
  final PromptRepository prompts;
  final JournalingGoal? goal;
  final bool goalFailed;
  final GoalRepository? goals;
  final ValueChanged<JournalingGoal>? onGoalChanged;
  final DateTime Function() clock;

  static DateTime _currentTime() => DateTime.now();

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  StreamSubscription<List<JournalEntry>>? _subscription;
  List<JournalEntry>? _cachedEntries;
  var _watchFailed = false;
  var _reportedWatchError = false;
  var _reportedGoalError = false;
  String? _selectedId;
  var _goalTabSelected = false;
  var _historyPages = 1;
  var _contentRevealed = false;
  String? _revealEntryId;
  var _revealEntryPrivate = false;
  var _privacyUpdating = false;
  late final TextEditingController _timesController;
  late JournalingPeriod _draftPeriod;
  var _savingGoal = false;

  @override
  void initState() {
    super.initState();
    _timesController = TextEditingController(
      text: widget.goal?.count.toString() ?? '',
    );
    _draftPeriod = widget.goal?.period ?? JournalingPeriod.day;
    _listenEntries();
    _reportGoalError();
  }

  @override
  void didUpdateWidget(JournalScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      _subscription?.cancel();
      _cachedEntries = null;
      _watchFailed = false;
      _reportedWatchError = false;
      _contentRevealed = false;
      _revealEntryId = null;
      _revealEntryPrivate = false;
      _historyPages = 1;
      _listenEntries();
    }
    if (widget.goalFailed && !oldWidget.goalFailed) {
      _reportedGoalError = false;
      _reportGoalError();
    }
    if (widget.goal != oldWidget.goal) {
      _syncFormFromGoal();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _timesController.dispose();
    super.dispose();
  }

  void _syncFormFromGoal() {
    final goal = widget.goal;
    _timesController.text = goal?.count.toString() ?? '';
    _draftPeriod = goal?.period ?? JournalingPeriod.day;
  }

  void _listenEntries() {
    _subscription = widget.repository.watch().listen(
      _onEntries,
      onError: _onWatchError,
    );
  }

  void _onEntries(List<JournalEntry> entries) {
    if (!mounted) {
      return;
    }
    final nextId = _reconcileJournalSelection(entries, _selectedId);
    JournalEntry? selected;
    if (nextId != null) {
      for (final entry in entries) {
        if (entry.id == nextId) {
          selected = entry;
          break;
        }
      }
    }
    setState(() {
      _cachedEntries = entries;
      _watchFailed = false;
      _selectedId = nextId;
      _rememberViewedEntry(selected);
    });
  }

  void _onWatchError(Object error, StackTrace stackTrace) {
    if (!mounted) {
      return;
    }
    setState(() {
      _watchFailed = true;
      _cachedEntries = null;
    });
    _reportWatchError();
  }

  Future<void> _submit({
    required String subject,
    required int mood,
    required String text,
    required bool private,
  }) async {
    await widget.repository.save(
      subject: subject,
      mood: mood,
      text: text,
      private: private,
    );
  }

  void _openEditor(BuildContext context, {JournalEntry? entry}) {
    Future<void> submit({
      required String subject,
      required int mood,
      required String text,
      required bool private,
    }) async {
      final editing = entry;
      if (editing == null) {
        await _submit(
          subject: subject,
          mood: mood,
          text: text,
          private: private,
        );
        return;
      }
      await widget.repository.update(
        entry: editing,
        subject: subject,
        mood: mood,
        text: text,
        private: private,
      );
    }

    openJournalEditor(
      context: context,
      desktop: desktopLayoutFor(context),
      onSubmit: submit,
      loadPrompts: widget.prompts.load,
      entry: entry,
    );
  }

  void _openEntry(BuildContext context, JournalEntry entry) {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (context) => _PhoneEntryScreen(
          repository: widget.repository,
          entry: entry,
          clock: widget.clock,
          onEdit: _openEditor,
        ),
      ),
    );
  }

  void _reportGoalError() {
    if (!widget.goalFailed || _reportedGoalError) {
      return;
    }
    _reportedGoalError = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !widget.goalFailed) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_goalFailed),
        ),
      );
    });
  }

  void _reportWatchError() {
    if (_reportedWatchError) {
      return;
    }
    _reportedWatchError = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_loadFailed),
        ),
      );
    });
  }

  Widget _phoneLayout(BuildContext context, ColorScheme scheme) {
    return Column(
      children: [
        _phoneHeader(context, scheme),
        _phoneTabs(context, scheme),
        Expanded(child: _journalBody(context, scheme, desktop: false)),
      ],
    );
  }

  Widget _desktopLayout(BuildContext context, ColorScheme scheme) {
    return Column(
      children: [
        _desktopHeader(context, scheme),
        _desktopTabs(context, scheme),
        Expanded(child: _journalBody(context, scheme, desktop: true)),
      ],
    );
  }

  Widget _journalBody(
    BuildContext context,
    ColorScheme scheme, {
    required bool desktop,
  }) {
    if (_goalTabSelected) {
      return desktop
          ? _desktopGoalPane(context, scheme)
          : _phoneGoalPane(context, scheme);
    }
    return _entriesBody(context, scheme, desktop: desktop);
  }

  Widget _phoneHeader(BuildContext context, ColorScheme scheme) {
    final theme = Theme.of(context);
    final metrics = theme.extension<AppMetrics>()!;
    final pill = _pillView();
    return ColoredBox(
      color: scheme.surface,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: metrics.barHeight),
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Journal',
                  key: const Key('journal-title'),
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (pill != null) _goalPill(context, pill),
            ],
          ),
        ),
      ),
    );
  }

  Widget _desktopHeader(BuildContext context, ColorScheme scheme) {
    final theme = Theme.of(context);
    final metrics = theme.extension<AppMetrics>()!;
    final pill = _pillView();
    return DecoratedBox(
      key: const Key('journal-header'),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: metrics.headerHeight),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Journal',
                  key: const Key('journal-title'),
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (pill != null) ...[
                const SizedBox(width: 16),
                _goalPill(context, pill),
              ],
              const SizedBox(width: 16),
              FilledButton.icon(
                key: const Key('journal-write'),
                onPressed: () => _openEditor(context),
                icon: const Icon(Icons.edit),
                label: const Text('Write'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  JournalingGoalView? _pillView() => _goalView(desktop: false);

  JournalingGoalView? _goalView({required bool desktop}) {
    final goal = widget.goal;
    final entries = _cachedEntries;
    if (widget.goalFailed || goal == null || entries == null || _watchFailed) {
      return null;
    }
    return journalingGoalView(
      goal: goal,
      now: widget.clock(),
      desktop: desktop,
      entries: [
        for (final entry in entries)
          JournalingGoalEntry(
            localDateTime: entry.localDateTime,
            createdAt: entry.createdAt,
            mood: entry.mood,
          ),
      ],
    );
  }

  Widget _goalPill(BuildContext context, JournalingGoalView view) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final foreground = view.met ? colors.success : scheme.onSurfaceVariant;
    final background = view.met
        ? colors.successContainer
        : scheme.surfaceContainerHigh;
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(100),
      child: InkWell(
        key: const Key('journal-goal-pill'),
        borderRadius: BorderRadius.circular(100),
        onTap: () => setState(() => _goalTabSelected = true),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                view.met ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 16,
                color: foreground,
              ),
              const SizedBox(width: 6),
              Text(
                view.pillLabel,
                style: theme.textTheme.labelLarge!.copyWith(color: foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _phoneTabs(BuildContext context, ColorScheme scheme) {
    return _tabBar(
      context,
      scheme,
      children: [
        Expanded(
          child: _journalTab(
            context,
            tabKey: const Key('journal-tab-entries'),
            icon: Icons.list,
            label: 'Entries',
            selected: !_goalTabSelected,
            expand: true,
            onTap: () => setState(() => _goalTabSelected = false),
          ),
        ),
        Expanded(
          child: _journalTab(
            context,
            tabKey: const Key('journal-tab-goal'),
            icon: Icons.flag,
            label: 'Goal',
            selected: _goalTabSelected,
            expand: true,
            onTap: () => setState(() => _goalTabSelected = true),
          ),
        ),
      ],
    );
  }

  Widget _desktopTabs(BuildContext context, ColorScheme scheme) {
    return _tabBar(
      context,
      scheme,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        _journalTab(
          context,
          tabKey: const Key('journal-tab-entries'),
          icon: Icons.list,
          label: 'Entries',
          selected: !_goalTabSelected,
          onTap: () => setState(() => _goalTabSelected = false),
        ),
        _journalTab(
          context,
          tabKey: const Key('journal-tab-goal'),
          icon: Icons.flag,
          label: 'Journaling Goal',
          selected: _goalTabSelected,
          onTap: () => setState(() => _goalTabSelected = true),
        ),
      ],
    );
  }

  Widget _tabBar(
    BuildContext context,
    ColorScheme scheme, {
    required List<Widget> children,
    EdgeInsetsGeometry padding = EdgeInsets.zero,
  }) {
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(
          bottom: BorderSide(
            color: scheme.outlineVariant,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: Padding(
        padding: padding,
        child: Row(children: children),
      ),
    );
  }

  Widget _journalTab(
    BuildContext context, {
    required Key tabKey,
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
    bool expand = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return Semantics(
      key: tabKey,
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? scheme.primary : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                children: [
                  Icon(icon, size: 18, color: color),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: theme.textTheme.labelLarge!.copyWith(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _phoneGoalPane(BuildContext context, ColorScheme scheme) {
    return _goalPane(context, scheme, desktop: false);
  }

  Widget _desktopGoalPane(BuildContext context, ColorScheme scheme) {
    return _goalPane(context, scheme, desktop: true);
  }

  Widget _goalPane(
    BuildContext context,
    ColorScheme scheme, {
    required bool desktop,
  }) {
    if (widget.goalFailed || _watchFailed) {
      return const SizedBox.shrink();
    }
    final view = _goalView(desktop: desktop);
    if (view == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('journal-goal-loading')),
      );
    }
    final slice = journalingHistorySlice(view.history, pages: _historyPages);
    final current = desktop
        ? _desktopCurrentGoal(context, view)
        : _phoneCurrentGoal(context, view);
    final change = desktop
        ? _desktopChangeGoal(context)
        : _phoneChangeGoal(context);
    final history = _historyCard(context, slice);
    return SingleChildScrollView(
      key: const Key('journal-goal-page'),
      padding: desktop
          ? const EdgeInsets.fromLTRB(28, 24, 28, 40)
          : const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: desktop
          ? LayoutBuilder(
              builder: (context, constraints) {
                if (!desktopGoalTwoColumnForWidth(constraints.maxWidth)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 16,
                    children: [current, change, history],
                  );
                }
                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: kDesktopGoalMaxWidth,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 400,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 16,
                            children: [current, change],
                          ),
                        ),
                        const SizedBox(width: 20),
                        Expanded(child: history),
                      ],
                    ),
                  ),
                );
              },
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [current, change, history],
            ),
    );
  }

  Widget _phoneCurrentGoal(BuildContext context, JournalingGoalView view) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    return _goalCard(
      context,
      key: const Key('journal-goal-current'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  view.settingTitle,
                  style: theme.textTheme.titleLarge,
                ),
              ),
              if (view.loggedToday) _todayChip(theme, colors),
            ],
          ),
          const SizedBox(height: 12),
          _progressTrack(context, view),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _stat(
                  context,
                  label: _capitalizeFirstWord(view.unit),
                  value: '${view.entryCount} of ${view.targetCount}',
                ),
              ),
              Expanded(
                child: _stat(
                  context,
                  label: _streakLabel,
                  value: view.currentStreakLabel,
                ),
              ),
              Expanded(
                child: _stat(
                  context,
                  label: _longestLabel,
                  value: view.longestStreakLabel,
                ),
              ),
            ],
          ),
          if (view.latestMood != null) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  _latestMoodLabel,
                  style: theme.textTheme.labelMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
                MoodSwatch(
                  key: const Key('journal-goal-mood'),
                  mood: view.latestMood!,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _desktopCurrentGoal(BuildContext context, JournalingGoalView view) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    return _goalCard(
      context,
      key: const Key('journal-goal-current'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.edit_note, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _currentGoalLabel,
                  style: theme.textTheme.titleSmall,
                ),
              ),
              if (view.loggedToday) _todayChip(theme, colors),
            ],
          ),
          const SizedBox(height: 8),
          Text(view.settingTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${view.entryCount} of ${view.targetCount}',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(width: 8),
              Text(
                view.unit,
                style: theme.textTheme.bodyMedium!.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _progressTrack(context, view),
          const SizedBox(height: 16),
          Wrap(
            spacing: 28,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.end,
            children: [
              _stat(
                context,
                label: _currentStreakLabel,
                value: view.currentStreakLabel,
              ),
              _stat(
                context,
                label: _longestStreakLabel,
                value: view.longestStreakLabel,
              ),
              if (view.latestMood != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _latestMoodLabel,
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 4),
                    MoodSwatch(
                      key: const Key('journal-goal-mood'),
                      mood: view.latestMood!,
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _phoneChangeGoal(BuildContext context) {
    return _changeGoalCard(context, desktop: false);
  }

  Widget _desktopChangeGoal(BuildContext context) {
    return _changeGoalCard(context, desktop: true);
  }

  Widget _changeGoalCard(BuildContext context, {required bool desktop}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final preview = _previewText(desktop: desktop);
    final canSave = _canSave && widget.goals != null && !_savingGoal;
    return _goalCard(
      context,
      key: const Key('journal-goal-change'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.tune, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Text(_changeGoalLabel, style: theme.textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                width: desktop ? 96 : 80,
                child: OutlineTextField(
                  label: _timesLabel,
                  fieldKey: const Key('journal-goal-times'),
                  controller: _timesController,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: LabeledField(
                  label: _perLabel,
                  child: SegmentedButton<JournalingPeriod>(
                    key: const Key('journal-goal-period'),
                    segments: const [
                      ButtonSegment(
                        value: JournalingPeriod.day,
                        label: Text('Day'),
                      ),
                      ButtonSegment(
                        value: JournalingPeriod.week,
                        label: Text('Week'),
                      ),
                      ButtonSegment(
                        value: JournalingPeriod.month,
                        label: Text('Month'),
                      ),
                    ],
                    selected: {_draftPeriod},
                    showSelectedIcon: false,
                    style: const ButtonStyle(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onSelectionChanged: (selected) {
                      setState(() => _draftPeriod = selected.single);
                    },
                  ),
                ),
              ),
            ],
          ),
          if (preview != null) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              key: const Key('journal-goal-preview'),
              decoration: BoxDecoration(
                color: theme.extension<AppColors>()!.infoContainer,
                borderRadius: BorderRadius.circular(
                  theme.extension<AppMetrics>()!.cardRadius,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info,
                      size: 20,
                      color: theme.extension<AppColors>()!.info,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(preview, style: theme.textTheme.bodyMedium),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                key: const Key('journal-goal-reset'),
                onPressed: _savingGoal ? null : _resetForm,
                child: const Text(_resetLabel),
              ),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('journal-goal-save-change'),
                onPressed: canSave ? _saveChange : null,
                child: const Text(_saveChangeLabel),
              ),
            ],
          ),
        ],
      ),
    );
  }

  int? get _parsedCount {
    final raw = _timesController.text.trim();
    if (raw.isEmpty || raw.contains('.') || raw.contains(',')) {
      return null;
    }
    final count = int.tryParse(raw);
    if (count == null || count < 1) {
      return null;
    }
    return count;
  }

  bool get _canSave {
    final goal = widget.goal;
    final count = _parsedCount;
    if (goal == null || count == null) {
      return false;
    }
    return count != goal.count || _draftPeriod != goal.period;
  }

  String? _previewText({required bool desktop}) {
    final goal = widget.goal;
    final entries = _cachedEntries;
    final count = _parsedCount;
    if (goal == null || entries == null || count == null || !_canSave) {
      return null;
    }
    return _changePreview(
      goal: goal,
      count: count,
      period: _draftPeriod,
      now: widget.clock(),
      entryDates: [
        for (final entry in entries)
          calendarDateFromDateTime(entry.localDateTime),
      ],
      desktop: desktop,
    );
  }

  void _resetForm() {
    setState(_syncFormFromGoal);
  }

  Future<void> _saveChange() async {
    final goals = widget.goals;
    final count = _parsedCount;
    if (goals == null || count == null || !_canSave) {
      return;
    }
    setState(() => _savingGoal = true);
    try {
      final saved = await goals.saveJournalingGoalChange(
        count: count,
        period: _draftPeriod,
      );
      if (!mounted) {
        return;
      }
      widget.onGoalChanged?.call(saved);
    } catch (_) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_goalSaveFailed),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _savingGoal = false);
      }
    }
  }

  Widget _historyCard(BuildContext context, JournalingHistorySlice slice) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metrics = theme.extension<AppMetrics>()!;
    return DecoratedBox(
      key: const Key('journal-goal-history'),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(
          color: scheme.outlineVariant,
          width: metrics.borderWidth,
        ),
        borderRadius: BorderRadius.circular(metrics.cardRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              children: [
                Icon(Icons.history, size: 20, color: scheme.primary),
                const SizedBox(width: 10),
                Text(_historyLabel, style: theme.textTheme.titleSmall),
              ],
            ),
          ),
          for (var i = 0; i < slice.rows.length; i++)
            _historyRow(context, slice.rows[i], index: i),
          if (slice.hasOlder)
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: scheme.outlineVariant,
                    width: metrics.borderWidth,
                  ),
                ),
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                  child: TextButton(
                    key: const Key('journal-goal-show-older'),
                    onPressed: () => setState(() => _historyPages += 1),
                    child: const Text(_showOlderPeriods),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _historyRow(
    BuildContext context,
    JournalingHistoryRow row, {
    required int index,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metrics = theme.extension<AppMetrics>()!;
    return DecoratedBox(
      key: Key('journal-history-$index'),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: scheme.outlineVariant,
            width: metrics.borderWidth,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
        child: row.kind == JournalingHistoryRowKind.marker
            ? Row(
                children: [
                  Icon(
                    Icons.swap_vert,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      row.primary,
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              )
            : Row(
                children: [
                  _resultIcon(context, row.verdict!),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.primary, style: theme.textTheme.titleSmall),
                        Text(
                          row.secondary,
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    row.trailing,
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _resultIcon(BuildContext context, PeriodVerdict verdict) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final (background, foreground, icon) = switch (verdict) {
      PeriodVerdict.met => (
        colors.successContainer,
        colors.success,
        Icons.check,
      ),
      PeriodVerdict.missed => (
        scheme.errorContainer,
        scheme.error,
        Icons.close,
      ),
      PeriodVerdict.inProgress => (
        colors.infoContainer,
        colors.info,
        Icons.pending,
      ),
      PeriodVerdict.partial || PeriodVerdict.interrupted => (
        scheme.surfaceContainerHigh,
        scheme.onSurfaceVariant,
        Icons.content_cut,
      ),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: SizedBox(
        width: 28,
        height: 28,
        child: Icon(icon, size: 18, color: foreground),
      ),
    );
  }

  Widget _goalCard(
    BuildContext context, {
    required Key key,
    required Widget child,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return DecoratedBox(
      key: key,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(
          color: scheme.outlineVariant,
          width: metrics.borderWidth,
        ),
        borderRadius: BorderRadius.circular(metrics.cardRadius),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
        child: child,
      ),
    );
  }

  Widget _stat(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelMedium!.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        Text(value, style: theme.textTheme.titleLarge),
      ],
    );
  }

  Widget _todayChip(ThemeData theme, AppColors colors) {
    return DecoratedBox(
      key: const Key('journal-goal-today'),
      decoration: BoxDecoration(
        color: colors.successContainer,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.check_circle, size: 15, color: colors.success),
            const SizedBox(width: 4),
            Text(
              _todayLabel,
              style: theme.textTheme.labelMedium!.copyWith(
                color: colors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _progressTrack(BuildContext context, JournalingGoalView view) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final fraction = view.targetCount == 0
        ? 0.0
        : (view.entryCount / view.targetCount).clamp(0.0, 1.0);
    return SizedBox(
      key: const Key('journal-goal-progress'),
      height: 8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: ColoredBox(
          color: scheme.surfaceContainerHigh,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction,
              child: ColoredBox(
                color: view.met ? colors.success : scheme.primary,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _entriesBody(
    BuildContext context,
    ColorScheme scheme, {
    required bool desktop,
  }) {
    if (_watchFailed) {
      return const SizedBox.shrink();
    }
    final entries = _cachedEntries;
    if (entries == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('journal-loading')),
      );
    }
    if (desktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _desktopListPane(context, scheme, entries),
          Expanded(child: _desktopDetailPane(context, entries)),
        ],
      );
    }
    return _phoneListPane(context, entries);
  }

  Widget _phoneListPane(BuildContext context, List<JournalEntry> entries) {
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    if (entries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
          child: EmptyState(
            key: const Key('journal-empty'),
            icon: Icons.edit_note,
            iconSize: 44,
            title: _emptyTitle,
            message: _emptyMessage,
            actionLabel: _emptyAction,
            actionIcon: Icons.edit,
            onAction: () => _openEditor(context),
          ),
        ),
      );
    }
    return Stack(
      children: [
        JournalEntryList(
          key: const Key('journal-list'),
          entries: entries,
          now: widget.clock(),
          headingPadding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          onOpen: (entry) => _openEntry(context, entry),
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            key: const Key('journal-write'),
            onPressed: () => _openEditor(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(metrics.cardRadius),
            ),
            icon: const Icon(Icons.edit),
            label: const Text('Write'),
          ),
        ),
      ],
    );
  }

  Widget _desktopListPane(
    BuildContext context,
    ColorScheme scheme,
    List<JournalEntry> entries,
  ) {
    final theme = Theme.of(context);
    final metrics = theme.extension<AppMetrics>()!;
    return SizedBox(
      key: const Key('journal-list-pane'),
      width: metrics.paneWidth,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          border: Border(
            right: BorderSide(
              color: scheme.outlineVariant,
              width: metrics.borderWidth,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: entries.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 32,
                      horizontal: 16,
                    ),
                    child: Text(
                      'No entries yet.',
                      key: const Key('journal-list-empty'),
                      style: theme.textTheme.bodyMedium!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                )
              : JournalEntryList(
                  key: const Key('journal-list'),
                  entries: entries,
                  now: widget.clock(),
                  selectedId: _selectedId,
                  headingPadding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
                  padding: EdgeInsets.zero,
                  onOpen: (entry) => setState(() {
                    _selectedId = entry.id;
                    _rememberViewedEntry(entry);
                  }),
                ),
        ),
      ),
    );
  }

  Widget _desktopDetailPane(BuildContext context, List<JournalEntry> entries) {
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return Padding(
      key: const Key('journal-detail-pane'),
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
      child: entries.isEmpty
          ? CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: metrics.paneWidth),
                      child: EmptyState(
                        key: const Key('journal-empty'),
                        icon: Icons.edit_note,
                        iconSize: 48,
                        title: _emptyTitle,
                        message: _emptyMessage,
                        actionLabel: _emptyAction,
                        actionIcon: Icons.edit,
                        onAction: () => _openEditor(context),
                      ),
                    ),
                  ),
                ),
              ],
            )
          : _selectedDetail(context, entries),
    );
  }

  Widget _selectedDetail(BuildContext context, List<JournalEntry> entries) {
    final entry = entries.firstWhere((entry) => entry.id == _selectedId);
    final note = journalEditableUntilNote(
      createdAt: entry.createdAt,
      now: widget.clock(),
    );
    final showEdit = _showJournalEdit(
      inWindow: note != null,
      private: entry.private,
      contentRevealed: _contentRevealed,
    );
    return SingleChildScrollView(
      child: JournalEntryDetail(
        entry: entry,
        when: journalDetailWhen(entry, includeYear: true),
        card: true,
        padding: EdgeInsets.zero,
        note: note,
        contentRevealed: _contentRevealed,
        onShowContent: () => setState(() => _contentRevealed = true),
        onHide: () => setState(() => _contentRevealed = false),
        onTogglePrivacy: _privacyUpdating ? null : () => _togglePrivacy(entry),
        onEdit: showEdit ? () => _openEditor(context, entry: entry) : null,
      ),
    );
  }

  Future<void> _togglePrivacy(JournalEntry entry) {
    return _togglePrivacyWhileIdle(
      updating: _privacyUpdating,
      begin: () => setState(() => _privacyUpdating = true),
      end: () => setState(() => _privacyUpdating = false),
      isMounted: () => mounted,
      context: context,
      repository: widget.repository,
      entry: entry,
    );
  }

  void _rememberViewedEntry(JournalEntry? entry) {
    _contentRevealed = _nextContentRevealed(
      revealed: _contentRevealed,
      previousId: _revealEntryId,
      id: entry?.id,
      previousPrivate: _revealEntryPrivate,
      private: entry?.private ?? false,
    );
    _revealEntryId = entry?.id;
    _revealEntryPrivate = entry?.private ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (desktopLayoutFor(context)) {
      return Scaffold(body: _desktopLayout(context, scheme));
    }
    return Scaffold(body: _phoneLayout(context, scheme));
  }
}

class _PhoneEntryScreen extends StatefulWidget {
  const _PhoneEntryScreen({
    required this.repository,
    required this.entry,
    required this.clock,
    required this.onEdit,
  });

  final JournalEntryRepository repository;
  final JournalEntry entry;
  final DateTime Function() clock;
  final void Function(BuildContext context, {JournalEntry? entry}) onEdit;

  @override
  State<_PhoneEntryScreen> createState() => _PhoneEntryScreenState();
}

class _PhoneEntryScreenState extends State<_PhoneEntryScreen> {
  StreamSubscription<List<JournalEntry>>? _subscription;
  late JournalEntry _entry;
  var _closed = false;
  var _contentRevealed = false;
  late String _revealEntryId;
  late bool _revealEntryPrivate;
  var _privacyUpdating = false;

  @override
  void initState() {
    super.initState();
    _entry = widget.entry;
    _revealEntryId = _entry.id;
    _revealEntryPrivate = _entry.private;
    _subscription = widget.repository.watch().listen(
      _onEntries,
      onError: _onWatchError,
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _onEntries(List<JournalEntry> entries) {
    if (!mounted) {
      return;
    }
    for (final candidate in entries) {
      if (candidate.id == widget.entry.id) {
        setState(() {
          _contentRevealed = _nextContentRevealed(
            revealed: _contentRevealed,
            previousId: _revealEntryId,
            id: candidate.id,
            previousPrivate: _revealEntryPrivate,
            private: candidate.private,
          );
          _revealEntryId = candidate.id;
          _revealEntryPrivate = candidate.private;
          _entry = candidate;
        });
        return;
      }
    }
    if (_closed || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    _closed = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  void _onWatchError(Object error, StackTrace stackTrace) {
    // Keep _entry on screen. The list listener already reports the failure.
  }

  Future<void> _togglePrivacy(JournalEntry entry) {
    return _togglePrivacyWhileIdle(
      updating: _privacyUpdating,
      begin: () => setState(() => _privacyUpdating = true),
      end: () => setState(() => _privacyUpdating = false),
      isMounted: () => mounted,
      context: context,
      repository: widget.repository,
      entry: entry,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metrics = theme.extension<AppMetrics>()!;
    final entry = _entry;
    final note = journalEditableUntilNote(
      createdAt: entry.createdAt,
      now: widget.clock(),
    );
    final showEdit = _showJournalEdit(
      inWindow: note != null,
      private: entry.private,
      contentRevealed: _contentRevealed,
    );
    return Scaffold(
      key: const Key('journal-entry-screen'),
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: metrics.barHeight),
              child: Padding(
                padding: const EdgeInsets.only(left: 4, right: 4),
                child: Row(
                  children: [
                    _BarIconButton(
                      buttonKey: const Key('journal-back'),
                      tooltip: 'Back',
                      icon: Icons.arrow_back,
                      color: scheme.onSurfaceVariant,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    Expanded(
                      child: Text(
                        journalEntryBarTitle(entry),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    if (showEdit)
                      _BarIconButton(
                        buttonKey: const Key('journal-edit'),
                        tooltip: 'Edit',
                        icon: Icons.edit,
                        color: scheme.onSurfaceVariant,
                        onPressed: () => widget.onEdit(context, entry: entry),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                child: JournalEntryDetail(
                  entry: entry,
                  when: journalDetailWhen(entry, includeYear: false),
                  note: note,
                  contentRevealed: _contentRevealed,
                  onShowContent: () => setState(() => _contentRevealed = true),
                  onHide: () => setState(() => _contentRevealed = false),
                  onTogglePrivacy: _privacyUpdating
                      ? null
                      : () => _togglePrivacy(entry),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BarIconButton extends StatelessWidget {
  const _BarIconButton({
    required this.buttonKey,
    required this.tooltip,
    required this.icon,
    required this.color,
    required this.onPressed,
  });

  final Key buttonKey;
  final String tooltip;
  final IconData icon;
  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 48,
      height: 48,
      child: IconButton(
        key: buttonKey,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        style: IconButton.styleFrom(
          foregroundColor: color,
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
          fixedSize: const Size(48, 48),
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: onPressed,
        icon: Icon(icon, color: color),
      ),
    );
  }
}

Future<void> _togglePrivacyWhileIdle({
  required bool updating,
  required VoidCallback begin,
  required VoidCallback end,
  required bool Function() isMounted,
  required BuildContext context,
  required JournalEntryRepository repository,
  required JournalEntry entry,
}) async {
  if (updating) {
    return;
  }
  begin();
  try {
    await _toggleEntryPrivacy(context, repository, entry);
  } finally {
    if (isMounted()) {
      end();
    }
  }
}

Future<void> _toggleEntryPrivacy(
  BuildContext context,
  JournalEntryRepository repository,
  JournalEntry entry,
) async {
  try {
    await repository.update(
      entry: entry,
      subject: entry.subject,
      mood: entry.mood,
      text: entry.text,
      private: !entry.private,
    );
  } catch (_) {
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        behavior: SnackBarBehavior.floating,
        content: Text(_privacyFailed),
      ),
    );
  }
}

bool _nextContentRevealed({
  required bool revealed,
  required String? previousId,
  required String? id,
  required bool previousPrivate,
  required bool private,
}) {
  if (previousId != id) {
    return false;
  }
  if (!previousPrivate && private) {
    return false;
  }
  return revealed;
}

bool _showJournalEdit({
  required bool inWindow,
  required bool private,
  required bool contentRevealed,
}) {
  if (!inWindow) {
    return false;
  }
  if (private && !contentRevealed) {
    return false;
  }
  return true;
}

String? _reconcileJournalSelection(
  List<JournalEntry> entries,
  String? current,
) {
  if (entries.isEmpty) {
    return null;
  }
  if (current != null && entries.any((entry) => entry.id == current)) {
    return current;
  }
  return entries.first.id;
}

int _periodRank(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 0,
    JournalingPeriod.week => 1,
    JournalingPeriod.month => 2,
  };
}

String _changePreview({
  required JournalingGoal goal,
  required int count,
  required JournalingPeriod period,
  required DateTime now,
  required List<String> entryDates,
  required bool desktop,
}) {
  final local = now.toLocal();
  final today = _previewDate(local);
  final yesterday = _previewDate(
    DateTime(local.year, local.month, local.day - 1),
  );
  final setting = _previewSetting(count, period);
  final historyWord = desktop ? 'your history' : 'history';
  final sentences = <String>['Takes effect today.'];
  if (period == goal.period) {
    sentences.add(
      _countOnlyPreview(period: period, today: local, setting: setting),
    );
    sentences.add(_earlierStay(period, historyWord));
    return sentences.join(' ');
  }
  if (_periodRank(period) > _periodRank(goal.period)) {
    final newPeriod = calendarPeriodContaining(date: today, period: period);
    final since = newPeriod.startDate.compareTo(goal.startDate) < 0
        ? goal.startDate
        : newPeriod.startDate;
    final counted = _countPreviewEntries(
      entryDates: entryDates,
      fromDate: since,
      throughDate: today,
    );
    final newPeriodLabel = _newPeriodLabel(period, local);
    final entryPhrase = counted == 1 ? '1 entry' : '$counted entries';
    if (desktop) {
      sentences.add(
        '$newPeriodLabel will be judged against $setting, and the $entryPhrase you\'ve made since ${_previewMonthDay(since, local.year)} count toward it.',
      );
    } else {
      sentences.add(
        '$newPeriodLabel will be judged against $setting, counting the $entryPhrase since ${_previewMonthDay(since, local.year)}.',
      );
    }
    final leftover = _leftoverRange(
      goal: goal,
      nextPeriod: period,
      today: today,
      nowYear: local.year,
      desktop: desktop,
    );
    if (leftover != null) {
      sentences.add(
        '$leftover stays as an interrupted ${_periodWord(goal.period)}.',
      );
    }
    sentences.add(
      '${_oldPeriodResults(goal.period)} through ${_previewMonthDay(yesterday, local.year)} stay in $historyWord.',
    );
    return sentences.join(' ');
  }

  final currentLabel = _currentPeriodLabel(period, local);
  sentences.add(
    '$currentLabel will be judged against $setting, counting entries from ${_previewMonthDay(today, local.year)}.',
  );
  final interrupted = _interruptedRange(
    goal: goal,
    today: today,
    nowYear: local.year,
    desktop: desktop,
  );
  if (interrupted != null) {
    sentences.add('$interrupted stays in history as interrupted.');
  }
  return sentences.join(' ');
}

String _countOnlyPreview({
  required JournalingPeriod period,
  required DateTime today,
  required String setting,
}) {
  return switch (period) {
    JournalingPeriod.day => 'Today will be judged against $setting.',
    JournalingPeriod.week => 'This week will be judged against $setting.',
    JournalingPeriod.month =>
      '${_monthName(today.month)} will be judged against $setting.',
  };
}

String _earlierStay(JournalingPeriod period, String historyWord) {
  return switch (period) {
    JournalingPeriod.day => 'Earlier days stay in $historyWord.',
    JournalingPeriod.week => 'Earlier weeks stay in $historyWord.',
    JournalingPeriod.month => 'Earlier months stay in $historyWord.',
  };
}

String _previewSetting(int count, JournalingPeriod period) {
  if (count == 1) {
    return 'once per ${_periodWord(period)}';
  }
  return '$count per ${_periodWord(period)}';
}

String _periodWord(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 'day',
    JournalingPeriod.week => 'week',
    JournalingPeriod.month => 'month',
  };
}

String _oldPeriodResults(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 'Daily results',
    JournalingPeriod.week => 'Weekly results',
    JournalingPeriod.month => 'Monthly results',
  };
}

String _newPeriodLabel(JournalingPeriod period, DateTime today) {
  return switch (period) {
    JournalingPeriod.day => 'Today',
    JournalingPeriod.week =>
      'the week of ${_previewMonthDay(_previewDate(calendarWeekStart(today)), today.year)}',
    JournalingPeriod.month => _monthName(today.month),
  };
}

DateTime calendarWeekStart(DateTime today) {
  final period = calendarPeriodContaining(
    date: _previewDate(today),
    period: JournalingPeriod.week,
  );
  return DateTime(
    int.parse(period.startDate.substring(0, 4)),
    int.parse(period.startDate.substring(5, 7)),
    int.parse(period.startDate.substring(8, 10)),
  );
}

String _currentPeriodLabel(JournalingPeriod period, DateTime today) {
  return switch (period) {
    JournalingPeriod.day => 'Today',
    JournalingPeriod.week => 'This week',
    JournalingPeriod.month => _monthName(today.month),
  };
}

String? _leftoverRange({
  required JournalingGoal goal,
  required JournalingPeriod nextPeriod,
  required String today,
  required int nowYear,
  required bool desktop,
}) {
  final oldPeriod = calendarPeriodContaining(date: today, period: goal.period);
  final newPeriod = calendarPeriodContaining(date: today, period: nextPeriod);
  final leftoverEnd = _previewDate(
    DateTime(
      int.parse(newPeriod.startDate.substring(0, 4)),
      int.parse(newPeriod.startDate.substring(5, 7)),
      int.parse(newPeriod.startDate.substring(8, 10)) - 1,
    ),
  );
  final leftoverStart = oldPeriod.startDate.compareTo(goal.startDate) < 0
      ? goal.startDate
      : oldPeriod.startDate;
  if (leftoverStart.compareTo(leftoverEnd) > 0) {
    return null;
  }
  return _rangeLabel(leftoverStart, leftoverEnd, nowYear, desktop);
}

String? _interruptedRange({
  required JournalingGoal goal,
  required String today,
  required int nowYear,
  required bool desktop,
}) {
  final oldPeriod = calendarPeriodContaining(date: today, period: goal.period);
  final end = _previewDate(
    DateTime(
      int.parse(today.substring(0, 4)),
      int.parse(today.substring(5, 7)),
      int.parse(today.substring(8, 10)) - 1,
    ),
  );
  final start = oldPeriod.startDate.compareTo(goal.startDate) < 0
      ? goal.startDate
      : oldPeriod.startDate;
  if (start.compareTo(end) > 0) {
    return null;
  }
  return _rangeLabel(start, end, nowYear, desktop);
}

String _rangeLabel(
  String startDate,
  String endDate,
  int nowYear,
  bool desktop,
) {
  if (startDate == endDate) {
    return _previewMonthDay(startDate, nowYear);
  }
  final start = _previewMonthDay(startDate, nowYear);
  final end = _previewMonthDay(endDate, nowYear);
  final sameMonth = startDate.substring(0, 7) == endDate.substring(0, 7);
  if (sameMonth && !desktop) {
    return '$start – ${int.parse(endDate.substring(8, 10))}';
  }
  return '$start – $end';
}

int _countPreviewEntries({
  required List<String> entryDates,
  required String fromDate,
  required String throughDate,
}) {
  var count = 0;
  for (final date in entryDates) {
    if (date.compareTo(fromDate) >= 0 && date.compareTo(throughDate) <= 0) {
      count += 1;
    }
  }
  return count;
}

String _previewDate(DateTime local) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${local.year.toString().padLeft(4, '0')}-${two(local.month)}-${two(local.day)}';
}

String _previewMonthDay(String date, int nowYear) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final year = int.parse(date.substring(0, 4));
  final month = int.parse(date.substring(5, 7));
  final day = int.parse(date.substring(8, 10));
  if (year == nowYear) {
    return '${months[month - 1]} $day';
  }
  return '${months[month - 1]} $day, $year';
}

String _monthName(int month) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  return months[month - 1];
}
