import 'package:hypomnema/core/constants/layout.dart'
    show desktopGoalTwoColumnForWidth;
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/domain/journal_list.dart';
import 'package:hypomnema/features/journal/domain/mood_trend.dart';
import 'package:hypomnema/features/journal/ui/journal_entry_detail.dart';
import 'package:hypomnema/features/journal/ui/journal_entry_list.dart';
import 'package:hypomnema/features/journal/ui/mood_swatch.dart';
import 'package:hypomnema/shared/ui/empty_state.dart';
import 'package:hypomnema/shared/ui/time_chart.dart';
import 'package:material_ui/material_ui.dart';

const _emptyTitle = 'No moods yet';
const _emptyMessage =
    'Each journal entry records a mood from 1 to 5. Your trend appears here after your first entry.';
const _emptyAction = 'Write your first entry';

class MoodTrend extends StatefulWidget {
  const MoodTrend({
    required this.entries,
    required this.watchFailed,
    required this.clock,
    required this.desktop,
    required this.onWrite,
    required this.onOpenEntry,
    required this.onEditEntry,
    required this.onTogglePrivacy,
    super.key,
  });

  final List<JournalEntry>? entries;
  final bool watchFailed;
  final DateTime Function() clock;
  final bool desktop;
  final VoidCallback onWrite;
  final ValueChanged<JournalEntry> onOpenEntry;
  final ValueChanged<JournalEntry> onEditEntry;
  final Future<void> Function(JournalEntry entry) onTogglePrivacy;

  @override
  State<MoodTrend> createState() => _MoodTrendState();
}

class _MoodTrendState extends State<MoodTrend> {
  var _range = MoodTrendRange.days30;
  DateTime? _selectedPeriod;
  String? _periodSelectedId;
  var _contentRevealed = false;
  String? _revealEntryId;
  var _revealEntryPrivate = false;
  var _privacyUpdating = false;

  @override
  Widget build(BuildContext context) {
    if (widget.watchFailed) {
      return const SizedBox.shrink();
    }
    final entries = widget.entries;
    if (entries == null) {
      return const Center(
        child: CircularProgressIndicator(key: Key('mood-trend-loading')),
      );
    }

    final now = widget.clock();
    final trend = computeMoodTrend(entries: entries, now: now, range: _range);
    final hasJournal = entries.isNotEmpty;
    final showPopulated = trend.points.isNotEmpty;

    if (_selectedPeriod != null) {
      final periodEntries = _periodEntries(entries, now);
      if (periodEntries.isEmpty) {
        _scheduleExitSelectedPeriod();
      } else {
        return _periodBody(context, entries, now);
      }
    }

    if (!showPopulated) {
      return widget.desktop
          ? _desktopEmptyLayout(context, showRangePicker: hasJournal)
          : _phoneEmptyLayout(context, showRangePicker: hasJournal);
    }

    return widget.desktop
        ? _desktopLayout(context, trend, now, entries)
        : _phoneLayout(context, trend, now, entries);
  }

  Widget _trendBodyForEntries(
    BuildContext context,
    List<JournalEntry> entries,
    DateTime now,
  ) {
    final trend = computeMoodTrend(entries: entries, now: now, range: _range);
    final hasJournal = entries.isNotEmpty;
    if (trend.points.isEmpty) {
      return widget.desktop
          ? _desktopEmptyLayout(context, showRangePicker: hasJournal)
          : _phoneEmptyLayout(context, showRangePicker: hasJournal);
    }
    return widget.desktop
        ? _desktopLayout(context, trend, now, entries)
        : _phoneLayout(context, trend, now, entries);
  }

  Widget _phoneLayout(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
    List<JournalEntry> entries,
  ) {
    return SingleChildScrollView(
      key: const Key('mood-trend-page'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _rangePicker(context),
          _phoneChartCard(context, trend, now, entries),
          _phoneSummaryRow(context, trend),
          _phoneNotes(context, trend),
        ],
      ),
    );
  }

  Widget _desktopLayout(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
    List<JournalEntry> entries,
  ) {
    return SingleChildScrollView(
      key: const Key('mood-trend-page'),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _desktopSummaryRow(context, trend),
          _desktopChartCard(context, trend, now, entries),
        ],
      ),
    );
  }

  Widget _phoneEmptyLayout(
    BuildContext context, {
    required bool showRangePicker,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (showRangePicker) _rangePicker(context),
          _trendCard(
            context,
            child: EmptyState(
              key: const Key('mood-trend-empty'),
              icon: Icons.show_chart,
              iconSize: 44,
              title: _emptyTitle,
              message: _emptyMessage,
              actionLabel: _emptyAction,
              actionIcon: Icons.edit,
              onAction: widget.onWrite,
            ),
          ),
        ],
      ),
    );
  }

  Widget _desktopEmptyLayout(
    BuildContext context, {
    required bool showRangePicker,
  }) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          if (showRangePicker) _rangePicker(context),
          _trendCard(
            context,
            child: EmptyState(
              key: const Key('mood-trend-empty'),
              icon: Icons.show_chart,
              iconSize: 48,
              title: _emptyTitle,
              message: _emptyMessage,
              actionLabel: _emptyAction,
              actionIcon: Icons.edit,
              onAction: widget.onWrite,
            ),
          ),
        ],
      ),
    );
  }

  void _scheduleExitSelectedPeriod() {
    if (_selectedPeriod == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedPeriod == null) {
        return;
      }
      setState(_clearSelectedPeriod);
    });
  }

  void _schedulePeriodSelectedId(
    String? selectedId,
    List<JournalEntry> periodEntries,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _selectedPeriod == null) {
        return;
      }
      if (selectedId == _periodSelectedId) {
        return;
      }
      setState(() {
        _periodSelectedId = selectedId;
        final entry = _entryById(periodEntries, selectedId);
        if (entry != null) {
          _rememberViewedEntry(entry);
        }
      });
    });
  }

  void _clearSelectedPeriod() {
    _selectedPeriod = null;
    _periodSelectedId = null;
    _contentRevealed = false;
    _revealEntryId = null;
    _revealEntryPrivate = false;
  }

  List<JournalEntry> _periodEntries(List<JournalEntry> entries, DateTime now) {
    final period = _selectedPeriod!;
    return _range.usesWeeklyPoints
        ? moodTrendEntriesForWeek(
            entries: entries,
            now: now,
            range: _range,
            weekSunday: period,
          )
        : moodTrendEntriesForDay(
            entries: entries,
            now: now,
            range: _range,
            day: period,
          );
  }

  Widget _periodBody(
    BuildContext context,
    List<JournalEntry> allEntries,
    DateTime now,
  ) {
    final periodEntries = _periodEntries(allEntries, now);
    if (periodEntries.isEmpty) {
      _scheduleExitSelectedPeriod();
      return _trendBodyForEntries(context, allEntries, now);
    }

    final selectedId = _reconcilePeriodSelectedId(
      periodEntries,
      _periodSelectedId,
    );
    if (selectedId != _periodSelectedId) {
      _schedulePeriodSelectedId(selectedId, periodEntries);
    }

    return widget.desktop
        ? _desktopPeriodLayout(
            context,
            periodEntries,
            now,
            selectedId: selectedId,
          )
        : _phonePeriodLayout(context, periodEntries, now);
  }

  Widget _phonePeriodLayout(
    BuildContext context,
    List<JournalEntry> periodEntries,
    DateTime now,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: _backButton(context),
        ),
        Expanded(child: _phonePeriodListPane(context, periodEntries, now)),
      ],
    );
  }

  Widget _desktopPeriodLayout(
    BuildContext context,
    List<JournalEntry> periodEntries,
    DateTime now, {
    required String? selectedId,
  }) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 16, 28, 0),
            child: _backButton(context),
          ),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _desktopPeriodListPane(
                  context,
                  periodEntries,
                  now,
                  selectedId: selectedId,
                ),
                Expanded(
                  child: _desktopPeriodDetailPane(
                    context,
                    periodEntries,
                    selectedId: selectedId,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _phonePeriodListPane(
    BuildContext context,
    List<JournalEntry> periodEntries,
    DateTime now,
  ) {
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return Stack(
      children: [
        JournalEntryList(
          key: const Key('mood-trend-period-list'),
          entries: periodEntries,
          now: now,
          headingPadding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          onOpen: widget.onOpenEntry,
        ),
        Positioned(
          right: 16,
          bottom: 16,
          child: FloatingActionButton.extended(
            key: const Key('journal-write'),
            onPressed: widget.onWrite,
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

  Widget _backButton(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('mood-trend-back'),
        onPressed: () => setState(_clearSelectedPeriod),
        icon: const Icon(Icons.arrow_back),
        label: const Text('Back'),
      ),
    );
  }

  Widget _desktopPeriodListPane(
    BuildContext context,
    List<JournalEntry> entries,
    DateTime now, {
    required String? selectedId,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return SizedBox(
      key: const Key('mood-trend-period-list-pane'),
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
          child: JournalEntryList(
            key: const Key('mood-trend-period-list'),
            entries: entries,
            now: now,
            selectedId: selectedId,
            headingPadding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
            padding: EdgeInsets.zero,
            onOpen: (entry) => setState(() {
              _periodSelectedId = entry.id;
              _rememberViewedEntry(entry);
            }),
          ),
        ),
      ),
    );
  }

  Widget _desktopPeriodDetailPane(
    BuildContext context,
    List<JournalEntry> entries, {
    required String? selectedId,
  }) {
    if (selectedId == null || entries.isEmpty) {
      return const SizedBox.shrink();
    }
    final entry = _entryById(entries, selectedId);
    if (entry == null) {
      return const SizedBox.shrink();
    }
    final note = journalEditableUntilNote(
      createdAt: entry.createdAt,
      now: widget.clock(),
    );
    final showEdit = _moodTrendShowEdit(
      inWindow: note != null,
      private: entry.private,
      contentRevealed: _contentRevealed,
    );
    return Padding(
      key: const Key('mood-trend-period-detail'),
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 48),
      child: SingleChildScrollView(
        child: JournalEntryDetail(
          entry: entry,
          when: journalDetailWhen(entry, includeYear: true),
          card: true,
          padding: EdgeInsets.zero,
          note: note,
          contentRevealed: _contentRevealed,
          onShowContent: () => setState(() => _contentRevealed = true),
          onHide: () => setState(() => _contentRevealed = false),
          onTogglePrivacy: _privacyUpdating
              ? null
              : () => _togglePeriodPrivacy(entry),
          onEdit: showEdit ? () => widget.onEditEntry(entry) : null,
        ),
      ),
    );
  }

  Future<void> _togglePeriodPrivacy(JournalEntry entry) async {
    if (_privacyUpdating) {
      return;
    }
    setState(() => _privacyUpdating = true);
    try {
      await widget.onTogglePrivacy(entry);
    } finally {
      if (mounted) {
        setState(() => _privacyUpdating = false);
      }
    }
  }

  void _rememberViewedEntry(JournalEntry entry) {
    _contentRevealed = _moodTrendNextContentRevealed(
      revealed: _contentRevealed,
      previousId: _revealEntryId,
      id: entry.id,
      previousPrivate: _revealEntryPrivate,
      private: entry.private,
    );
    _revealEntryId = entry.id;
    _revealEntryPrivate = entry.private;
  }

  void _selectChartPeriod(
    DateTime date,
    List<JournalEntry> entries,
    DateTime now,
  ) {
    final periodEntries = _range.usesWeeklyPoints
        ? moodTrendEntriesForWeek(
            entries: entries,
            now: now,
            range: _range,
            weekSunday: date,
          )
        : moodTrendEntriesForDay(
            entries: entries,
            now: now,
            range: _range,
            day: date,
          );
    setState(() {
      _selectedPeriod = date;
      _periodSelectedId = periodEntries.isNotEmpty
          ? periodEntries.first.id
          : null;
      _contentRevealed = false;
      _revealEntryId = null;
      _revealEntryPrivate = false;
    });
  }

  Widget _rangePicker(BuildContext context) {
    return SegmentedButton<MoodTrendRange>(
      key: const Key('mood-trend-range'),
      segments: const [
        ButtonSegment(value: MoodTrendRange.days30, label: Text('30 days')),
        ButtonSegment(value: MoodTrendRange.days90, label: Text('90 days')),
        ButtonSegment(value: MoodTrendRange.year1, label: Text('1 year')),
      ],
      selected: {_range},
      showSelectedIcon: false,
      expandedInsets: widget.desktop ? null : EdgeInsets.zero,
      style: const ButtonStyle(
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onSelectionChanged: (selected) {
        setState(() {
          _range = selected.single;
          _selectedPeriod = null;
          _periodSelectedId = null;
          _contentRevealed = false;
        });
      },
    );
  }

  Widget _desktopSummaryRow(BuildContext context, MoodTrendResult trend) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!desktopGoalTwoColumnForWidth(constraints.maxWidth)) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.average,
              ),
              _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.entries,
              ),
              _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.periods,
              ),
            ],
          );
        }
        return Row(
          children: [
            Expanded(
              child: _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.average,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.entries,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _desktopSummaryCard(
                context,
                trend: trend,
                kind: _SummaryKind.periods,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _desktopSummaryCard(
    BuildContext context, {
    required MoodTrendResult trend,
    required _SummaryKind kind,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = trend.summary;
    return _trendCard(
      context,
      child: Row(
        children: [
          switch (kind) {
            _SummaryKind.average => MoodSwatch(
              mood: summary.averageMood,
              size: MoodSwatchSize.large,
            ),
            _SummaryKind.entries => Icon(
              Icons.edit_note,
              size: 32,
              color: scheme.primary,
            ),
            _SummaryKind.periods => Icon(
              Icons.event_available,
              size: 32,
              color: scheme.primary,
            ),
          },
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (kind != _SummaryKind.average)
                  Text(switch (kind) {
                    _SummaryKind.entries => '${summary.entryCount}',
                    _SummaryKind.periods => '${summary.periodsWithEntry}',
                    _SummaryKind.average => '',
                  }, style: theme.textTheme.headlineSmall),
                Text(switch (kind) {
                  _SummaryKind.average => 'Average mood',
                  _SummaryKind.entries => 'Entries, including private',
                  _SummaryKind.periods =>
                    _range.usesWeeklyPoints
                        ? 'Weeks with an entry'
                        : 'Days with an entry',
                }, style: theme.textTheme.labelLarge),
                if (kind == _SummaryKind.average)
                  Text(
                    _desktopAverageRangeLabel(_range),
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _phoneSummaryRow(BuildContext context, MoodTrendResult trend) {
    final summary = trend.summary;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: _trendCard(
            context,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                MoodSwatch(
                  mood: summary.averageMood,
                  size: MoodSwatchSize.large,
                ),
                const SizedBox(height: 6),
                Text('Avg mood', style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _trendCard(
            context,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  '${summary.entryCount}',
                  style: theme.textTheme.titleLarge,
                ),
                Text('Entries', style: theme.textTheme.labelMedium),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _trendCard(
            context,
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Text(
                  '${summary.periodsWithEntry}',
                  style: theme.textTheme.titleLarge,
                ),
                Text(
                  _range.usesWeeklyPoints ? 'Weeks' : 'Days',
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _desktopChartCard(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
    List<JournalEntry> entries,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return _trendCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.show_chart, size: 20, color: scheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _desktopChartTitle(trend),
                  key: const Key('mood-trend-chart-title'),
                  style: theme.textTheme.titleSmall,
                ),
              ),
              _rangePicker(context),
            ],
          ),
          const SizedBox(height: 12),
          _chart(context, trend, now, entries, desktop: true),
          const SizedBox(height: 12),
          _desktopNotes(context, trend),
        ],
      ),
    );
  }

  Widget _phoneChartCard(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
    List<JournalEntry> entries,
  ) {
    final theme = Theme.of(context);
    return _trendCard(
      context,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _phoneChartTitle(trend),
            key: const Key('mood-trend-chart-title'),
            style: theme.textTheme.titleSmall,
          ),
          if (_phoneChartSubtitle(trend) != null) ...[
            const SizedBox(height: 4),
            Text(
              _phoneChartSubtitle(trend)!,
              key: const Key('mood-trend-chart-range'),
              style: theme.textTheme.bodySmall!.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          _chart(context, trend, now, entries, desktop: false),
        ],
      ),
    );
  }

  Widget _chart(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
    List<JournalEntry> entries, {
    required bool desktop,
  }) {
    final chartPoints = [
      for (final point in trend.points)
        TimeChartPoint(date: point.date, value: point.mood.toDouble()),
    ];
    final connect = trend.connectToNext;
    final today = DateTime(now.year, now.month, now.day);
    final scroll = !desktop && _phoneChartScrolls(_range);
    return TimeChart(
      key: const Key('mood-trend-chart'),
      axisStart: trend.bounds.axisStart,
      axisEnd: trend.bounds.axisEnd,
      points: chartPoints,
      connectToNext: connect,
      yMin: 0.5,
      yMax: 5.5,
      yTicks: const [1, 2, 3, 4, 5],
      xTicks: moodTrendChartTicks(
        range: _range,
        rangeStart: trend.bounds.rangeStart,
        axisStart: trend.bounds.axisStart,
        now: now,
        desktop: desktop,
      ),
      today: today,
      height: desktop ? 280 : 230,
      pinYAxis: scroll,
      pixelsPerDay: scroll ? _phonePixelsPerDay(_range) : null,
      pinnedYAxis: scroll ? _phoneMoodYAxis(context) : null,
      moodAxis: desktop,
      pointSize: kTimeChartMoodPointSize,
      pointBuilder: (context, point) {
        return GestureDetector(
          key: Key(
            'mood-chart-point-${point.date.year}-'
            '${point.date.month.toString().padLeft(2, '0')}-'
            '${point.date.day.toString().padLeft(2, '0')}',
          ),
          onTap: () => _selectChartPeriod(point.date, entries, now),
          child: _ChartMoodPoint(mood: point.value.round()),
        );
      },
    );
  }

  Widget _phoneMoodYAxis(BuildContext context) {
    const ticks = [1, 2, 3, 4, 5];
    return SizedBox(
      height: 230,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final mood in ticks)
            Positioned(
              left: 4,
              top: _yForMood(mood, 230) - 9,
              child: _ChartMoodPoint(mood: mood),
            ),
        ],
      ),
    );
  }

  double _yForMood(int mood, double height) {
    return kTimeChartMarginTop +
        (5.5 - mood) /
            (5.5 - 0.5) *
            (height - kTimeChartMarginTop - kTimeChartMarginBottom);
  }

  Widget _desktopNotes(BuildContext context, MoodTrendResult trend) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall!.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Wrap(
      spacing: 20,
      runSpacing: 8,
      children: [
        _noteLine(context, Icons.calendar_view_day, _unitNote(trend), style),
        _noteLine(
          context,
          Icons.more_horiz,
          'No point means no entries, not an unknown mood',
          style,
        ),
        _noteLine(
          context,
          Icons.link_off,
          'The line breaks after 7 or more days without entries',
          style,
        ),
      ],
    );
  }

  Widget _phoneNotes(BuildContext context, MoodTrendResult trend) {
    final style = Theme.of(context).textTheme.bodySmall!
        .copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(_phoneUnitNote(trend), style: style),
        Text(
          'No point means no entries. The line breaks after 7 or more days without entries.',
          style: style,
        ),
        Text('Private entries are included.', style: style),
      ],
    );
  }

  Widget _noteLine(
    BuildContext context,
    IconData icon,
    String text,
    TextStyle? style,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: style?.color),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: style)),
      ],
    );
  }

  Widget _trendCard(
    BuildContext context, {
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
  }) {
    final scheme = Theme.of(context).colorScheme;
    final metrics = Theme.of(context).extension<AppMetrics>()!;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(
          color: scheme.outlineVariant,
          width: metrics.borderWidth,
        ),
        borderRadius: BorderRadius.circular(metrics.cardRadius),
      ),
      child: Padding(padding: padding, child: child),
    );
  }

  String _desktopChartTitle(MoodTrendResult trend) {
    final mode = _range.usesWeeklyPoints ? 'Weekly mood' : 'Daily mood';
    return '$mode · ${_formatRangeLabel(trend.bounds.rangeStart, trend.bounds.rangeEnd)}';
  }

  String _phoneChartTitle(MoodTrendResult trend) {
    return _range.usesWeeklyPoints ? 'Weekly mood' : 'Daily mood';
  }

  String? _phoneChartSubtitle(MoodTrendResult trend) {
    final range = _formatRangeLabel(
      trend.bounds.rangeStart,
      trend.bounds.rangeEnd,
    );
    final swipe = switch (_range) {
      MoodTrendRange.days30 => 'swipe for earlier days',
      MoodTrendRange.year1 => 'swipe for earlier weeks',
      MoodTrendRange.days90 => null,
    };
    if (swipe == null) {
      return range;
    }
    return '$range · $swipe';
  }

  String _unitNote(MoodTrendResult trend) {
    return _range.usesWeeklyPoints
        ? "One point per week: that week's average mood, rounded"
        : "One point per day: that day's average mood, rounded";
  }

  String _phoneUnitNote(MoodTrendResult trend) {
    final note = _unitNote(trend);
    return note.endsWith('.') ? note : '$note.';
  }

  bool _phoneChartScrolls(MoodTrendRange range) =>
      range == MoodTrendRange.days30 || range == MoodTrendRange.year1;

  double _phonePixelsPerDay(MoodTrendRange range) => switch (range) {
    MoodTrendRange.days30 => 22,
    MoodTrendRange.year1 => 3,
    MoodTrendRange.days90 => 12,
  };

  String _formatRangeLabel(DateTime start, DateTime end) {
    final sameYear = start.year == end.year;
    if (sameYear) {
      return '${_monthDay(start)} – ${_monthDay(end, includeYear: start.year != end.year)}';
    }
    return '${_monthDay(start, includeYear: true)} – ${_monthDay(end, includeYear: true)}';
  }
}

enum _SummaryKind { average, entries, periods }

JournalEntry? _entryById(List<JournalEntry> entries, String? id) {
  if (id == null) {
    return null;
  }
  for (final entry in entries) {
    if (entry.id == id) {
      return entry;
    }
  }
  return null;
}

String? _reconcilePeriodSelectedId(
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

bool _moodTrendNextContentRevealed({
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

bool _moodTrendShowEdit({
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

String _desktopAverageRangeLabel(MoodTrendRange range) => switch (range) {
  MoodTrendRange.days30 => 'Last 30 days, rounded',
  MoodTrendRange.days90 => 'Last 90 days, rounded',
  MoodTrendRange.year1 => 'Last year, rounded',
};

const _months = [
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

String _monthDay(DateTime date, {bool includeYear = false}) {
  final month = _months[date.month - 1];
  if (includeYear) {
    return '$month ${date.day}, ${date.year}';
  }
  return '$month ${date.day}';
}

List<TimeChartTick> moodTrendChartTicks({
  required MoodTrendRange range,
  required DateTime rangeStart,
  required DateTime axisStart,
  required DateTime now,
  required bool desktop,
}) {
  final today = DateTime(now.year, now.month, now.day);
  final rangeStartDay = DateTime(
    rangeStart.year,
    rangeStart.month,
    rangeStart.day,
  );
  final ticks = <TimeChartTick>[];

  if (range == MoodTrendRange.days30) {
    var day = DateTime(axisStart.year, axisStart.month, axisStart.day + 3);
    while (day.isBefore(today)) {
      ticks.add(TimeChartTick(date: day, label: _monthDay(day)));
      day = DateTime(day.year, day.month, day.day + 7);
    }
    if (ticks.isEmpty || !_sameCalendarDay(ticks.last.date, today)) {
      ticks.add(TimeChartTick(date: today, label: _monthDay(today)));
    }
    return ticks;
  }

  if (range == MoodTrendRange.days90) {
    if (desktop) {
      ticks.add(
        TimeChartTick(date: rangeStartDay, label: _monthDay(rangeStartDay)),
      );
    }
    var cursor = _firstMonthStartOnOrAfter(rangeStartDay);
    if (cursor.isBefore(rangeStartDay)) {
      cursor = _nextMonthStart(cursor);
    }
    while (!cursor.isAfter(today)) {
      if (desktop && _sameCalendarDay(cursor, rangeStartDay)) {
        cursor = _nextMonthStart(cursor);
        continue;
      }
      if (!desktop && !cursor.isAfter(rangeStartDay)) {
        cursor = _nextMonthStart(cursor);
        continue;
      }
      ticks.add(TimeChartTick(date: cursor, label: _monthAbbrev(cursor)));
      cursor = _nextMonthStart(cursor);
    }
    return ticks;
  }

  var cursor = _firstMonthStartOnOrAfter(rangeStartDay);
  if (cursor.isBefore(rangeStartDay)) {
    cursor = _nextMonthStart(cursor);
  }
  while (!cursor.isAfter(today)) {
    ticks.add(
      TimeChartTick(
        date: cursor,
        label: _yearRangeMonthLabel(
          cursor,
          rangeStartDay: rangeStartDay,
          today: today,
        ),
      ),
    );
    cursor = _addMonths(cursor, 2);
  }
  return ticks;
}

bool _sameCalendarDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

DateTime _firstMonthStartOnOrAfter(DateTime day) =>
    DateTime(day.year, day.month, 1);

DateTime _nextMonthStart(DateTime monthStart) {
  assert(monthStart.day == 1);
  if (monthStart.month == 12) {
    return DateTime(monthStart.year + 1, 1, 1);
  }
  return DateTime(monthStart.year, monthStart.month + 1, 1);
}

DateTime _addMonths(DateTime monthStart, int months) {
  assert(monthStart.day == 1);
  final zeroBased = monthStart.month - 1 + months;
  final year = monthStart.year + zeroBased ~/ 12;
  final month = zeroBased % 12 + 1;
  return DateTime(year, month, 1);
}

String _monthAbbrev(DateTime date) => _months[date.month - 1];

String _yearRangeMonthLabel(
  DateTime tick, {
  required DateTime rangeStartDay,
  required DateTime today,
}) {
  final abbrev = _monthAbbrev(tick);
  if (rangeStartDay.year < today.year && tick.month == 1) {
    return '$abbrev ${tick.year}';
  }
  return abbrev;
}

class _ChartMoodPoint extends StatelessWidget {
  const _ChartMoodPoint({required this.mood});

  final int mood;

  static const _fills = <Color>[
    Color(0xFFE5534B),
    Color(0xFFF28C38),
    Color(0xFFF5C842),
    Color(0xFFA8CC4A),
    Color(0xFF4CAF50),
  ];

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 16,
      height: 16,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: _fills[mood.clamp(1, 5) - 1],
          borderRadius: BorderRadius.circular(4),
          border: dark
              ? Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 1.5,
                )
              : Border.all(
                  color: Theme.of(context).colorScheme.surface,
                  width: 1.5,
                ),
        ),
        child: Center(
          child: Text(
            '$mood',
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: Color(0xFF111111),
            ),
          ),
        ),
      ),
    );
  }
}
