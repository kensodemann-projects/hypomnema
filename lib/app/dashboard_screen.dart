import 'dart:async';
import 'dart:math' as math;

import 'package:hypomnema/app/dashboard_summary.dart';
import 'package:hypomnema/core/constants/layout.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/journal/data/journal_entry_repository.dart';
import 'package:hypomnema/features/journal/data/prompt_repository.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/ui/journal_editor.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _goalFailed = 'The journaling goal could not be loaded.';
const _entriesFailed = 'The entries could not be loaded.';
const _noEntriesYet = 'No entries yet';
const _latestMood = 'Latest mood';
const _todayLabel = 'Today';
const _writeLabel = 'Write';
const _journalingLabel = 'Journaling';
const _dashboardTitle = 'Dashboard';

const _desktopMinColumnWidth = 300.0;
const _desktopGridGap = 16.0;
const _desktopBodyPadding = EdgeInsets.fromLTRB(28, 24, 28, 40);
const _journalWashDegrees = 160.0;

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    required this.goal,
    required this.goalFailed,
    required this.onOpenJournal,
    this.clock = _currentTime,
    super.key,
  });

  final JournalingGoal? goal;
  final bool goalFailed;
  final VoidCallback onOpenJournal;
  final DateTime Function() clock;

  static DateTime _currentTime() => DateTime.now();

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  StreamSubscription<List<JournalEntry>>? _subscription;
  JournalEntryRepository? _watchedRepository;
  List<JournalEntry>? _cachedEntries;
  var _watchFailed = false;
  var _reportedWatchError = false;
  var _reportedGoalError = false;

  @override
  void initState() {
    super.initState();
    _reportGoalError();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncEntryWatch(context.read<JournalEntryRepository>());
  }

  void _syncEntryWatch(JournalEntryRepository repository) {
    if (_watchedRepository == repository) {
      return;
    }
    _watchedRepository = repository;
    _subscription?.cancel();
    _cachedEntries = null;
    _watchFailed = false;
    _reportedWatchError = false;
    _listenEntries(repository);
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.goalFailed && !oldWidget.goalFailed) {
      _reportedGoalError = false;
      _reportGoalError();
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _listenEntries(JournalEntryRepository repository) {
    _subscription = repository.watch().listen(
      _onEntries,
      onError: _onWatchError,
    );
  }

  void _onEntries(List<JournalEntry> entries) {
    if (!mounted) {
      return;
    }
    setState(() {
      _cachedEntries = entries;
      _watchFailed = false;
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
      if (!mounted || !_watchFailed) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Text(_entriesFailed),
        ),
      );
    });
  }

  void _openWrite(BuildContext context) {
    final journalEntries = context.read<JournalEntryRepository>();
    final prompts = context.read<PromptRepository>();
    openJournalEditor(
      context: context,
      desktop: desktopLayoutFor(context),
      onSubmit:
          ({
            required String subject,
            required int mood,
            required String text,
            required bool private,
          }) async {
            await journalEntries.save(
              subject: subject,
              mood: mood,
              text: text,
              private: private,
            );
          },
      loadPrompts: prompts.load,
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<JournalEntryRepository>();
    if (desktopLayoutFor(context)) {
      return _desktopLayout(context);
    }
    return _phoneLayout(context);
  }

  Widget _phoneLayout(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metrics = theme.extension<AppMetrics>()!;
    final header = dashboardHeader(now: widget.clock());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: scheme.surface,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: metrics.barHeight),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _dashboardTitle,
                      key: const Key('dashboard-title'),
                      style: theme.textTheme.titleLarge!.copyWith(
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      header.phone,
                      key: const Key('dashboard-date'),
                      style: theme.textTheme.bodySmall!.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Expanded(child: _body(context, desktop: false)),
      ],
    );
  }

  Widget _desktopLayout(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final metrics = theme.extension<AppMetrics>()!;
    final header = dashboardHeader(now: widget.clock());
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _dashboardTitle,
                    key: const Key('dashboard-title'),
                    style: theme.textTheme.titleLarge!.copyWith(
                      color: scheme.onSurface,
                    ),
                  ),
                  Text(
                    header.desktop,
                    key: const Key('dashboard-date'),
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(child: _body(context, desktop: true)),
      ],
    );
  }

  Widget _body(BuildContext context, {required bool desktop}) {
    if (widget.goalFailed || _watchFailed) {
      return const SizedBox.shrink();
    }
    final goal = widget.goal;
    final entries = _cachedEntries;
    if (goal == null || entries == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('dashboard-loading')),
      );
    }
    final summary = journalingPanelSummary(
      goal: goal,
      now: widget.clock(),
      entries: [
        for (final entry in entries)
          DashboardEntry(
            localDateTime: entry.localDateTime,
            createdAt: entry.createdAt,
            mood: entry.mood,
          ),
      ],
    );
    if (desktop) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final innerWidth = math.max(
            0.0,
            constraints.maxWidth - _desktopBodyPadding.horizontal,
          );
          final width = _desktopPanelWidth(innerWidth);
          return SingleChildScrollView(
            padding: _desktopBodyPadding,
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: _journalingPanel(
                  context,
                  summary: summary,
                  desktop: true,
                ),
              ),
            ),
          );
        },
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: _journalingPanel(context, summary: summary, desktop: false),
    );
  }

  Widget _journalingPanel(
    BuildContext context, {
    required JournalingPanelSummary summary,
    required bool desktop,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppColors>()!;
    final metrics = theme.extension<AppMetrics>()!;
    final washEnd = _cssGradientEnd(_journalWashDegrees);
    final fillFraction = summary.targetCount == 0
        ? 0.0
        : (summary.entryCount / summary.targetCount).clamp(0.0, 1.0);
    final fillColor = summary.met ? colors.success : scheme.primary;

    return Material(
      key: const Key('journaling-panel'),
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment(-washEnd.x, -washEnd.y),
            end: washEnd,
            colors: [scheme.primaryContainer, scheme.surface, scheme.surface],
            stops: const [0, 0.7, 1],
          ),
          border: Border.all(
            color: scheme.outlineVariant,
            width: metrics.borderWidth,
          ),
          borderRadius: BorderRadius.circular(metrics.cardRadius),
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: desktop ? 196 : 0),
          child: Padding(
            padding: desktop
                ? const EdgeInsets.fromLTRB(18, 16, 18, 16)
                : const EdgeInsets.fromLTRB(16, 14, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: desktop ? 10 : 8,
              children: [
                InkWell(
                  onTap: widget.onOpenJournal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: desktop ? 10 : 8,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.edit_note,
                                      size: 16,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      _journalingLabel,
                                      style: theme.textTheme.labelMedium!
                                          .copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                                Text(
                                  summary.setting,
                                  style: theme.textTheme.titleMedium!.copyWith(
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (summary.loggedToday) _todayChip(theme, colors),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              '${summary.entryCount} of ${summary.targetCount}',
                              style: theme.textTheme.headlineMedium!.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              summary.unit,
                              style: theme.textTheme.bodyMedium!.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (!desktop && summary.latestMood != null) ...[
                            const Spacer(),
                            MoodSwatch(
                              key: const Key('journaling-mood'),
                              mood: summary.latestMood!,
                            ),
                          ],
                        ],
                      ),
                      _progressTrack(
                        key: const Key('journaling-progress'),
                        trackColor: scheme.surfaceContainerHigh,
                        fillColor: fillColor,
                        fraction: fillFraction,
                      ),
                      if (summary.latestMood == null)
                        Text(
                          _noEntriesYet,
                          style: theme.textTheme.bodySmall!.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        )
                      else if (desktop)
                        Row(
                          children: [
                            Text(
                              _latestMood,
                              style: theme.textTheme.bodySmall!.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 8),
                            MoodSwatch(
                              key: const Key('journaling-mood'),
                              mood: summary.latestMood!,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    key: const Key('journaling-write'),
                    onPressed: () => _openWrite(context),
                    icon: const Icon(Icons.edit),
                    label: const Text(_writeLabel),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _todayChip(ThemeData theme, AppColors colors) {
    return DecoratedBox(
      key: const Key('journaling-today'),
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

  Widget _progressTrack({
    required Key key,
    required Color trackColor,
    required Color fillColor,
    required double fraction,
  }) {
    return SizedBox(
      key: key,
      height: 8,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: ColoredBox(
          color: trackColor,
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: fraction,
              child: ColoredBox(color: fillColor),
            ),
          ),
        ),
      ),
    );
  }
}

double _desktopPanelWidth(double available) {
  final columns = math.max(
    1,
    ((available + _desktopGridGap) / (_desktopMinColumnWidth + _desktopGridGap))
        .floor(),
  );
  return (available - _desktopGridGap * (columns - 1)) / columns;
}

Alignment _cssGradientEnd(double degrees) {
  final radians = degrees * math.pi / 180;
  return Alignment(math.sin(radians), -math.cos(radians));
}
