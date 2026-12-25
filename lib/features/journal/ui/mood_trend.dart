import 'package:hypomnema/core/constants/layout.dart'
    show desktopGoalTwoColumnForWidth;
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/features/journal/domain/journal_entry.dart';
import 'package:hypomnema/features/journal/domain/mood_trend.dart';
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
    super.key,
  });

  final List<JournalEntry>? entries;
  final bool watchFailed;
  final DateTime Function() clock;
  final bool desktop;
  final VoidCallback onWrite;

  @override
  State<MoodTrend> createState() => _MoodTrendState();
}

class _MoodTrendState extends State<MoodTrend> {
  var _range = MoodTrendRange.days30;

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

    if (!showPopulated) {
      return _emptyBody(context, showRangePicker: hasJournal);
    }

    return widget.desktop
        ? _desktopBody(context, trend, now)
        : _phoneBody(context, trend, now);
  }

  Widget _emptyBody(BuildContext context, {required bool showRangePicker}) {
    final padding = widget.desktop
        ? const EdgeInsets.fromLTRB(28, 24, 28, 40)
        : const EdgeInsets.fromLTRB(16, 8, 16, 24);
    return SingleChildScrollView(
      padding: padding,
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
              iconSize: widget.desktop ? 48 : 44,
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

  Widget _phoneBody(BuildContext context, MoodTrendResult trend, DateTime now) {
    return SingleChildScrollView(
      key: const Key('mood-trend-page'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _rangePicker(context),
          _phoneChartCard(context, trend, now),
          _phoneSummaryRow(context, trend),
          _phoneNotes(context, trend),
        ],
      ),
    );
  }

  Widget _desktopBody(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now,
  ) {
    return SingleChildScrollView(
      key: const Key('mood-trend-page'),
      padding: const EdgeInsets.fromLTRB(28, 24, 28, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          _desktopSummaryRow(context, trend),
          _desktopChartCard(context, trend, now),
        ],
      ),
    );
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
        setState(() => _range = selected.single);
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
          _chart(context, trend, now, desktop: true),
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
          _chart(context, trend, now, desktop: false),
        ],
      ),
    );
  }

  Widget _chart(
    BuildContext context,
    MoodTrendResult trend,
    DateTime now, {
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
        axisStart: trend.bounds.axisStart,
        axisEnd: trend.bounds.axisEnd,
        now: now,
      ),
      today: today,
      height: desktop ? 280 : 230,
      pinYAxis: scroll,
      pixelsPerDay: scroll ? _phonePixelsPerDay(_range) : null,
      pinnedYAxis: scroll ? _phoneMoodYAxis(context) : null,
      moodAxis: desktop,
      pointBuilder: (context, point) {
        return _ChartMoodPoint(mood: point.value.round());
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
  required DateTime axisStart,
  required DateTime axisEnd,
  required DateTime now,
}) {
  final ticks = <TimeChartTick>[];
  final end = DateTime(axisEnd.year, axisEnd.month, axisEnd.day);
  if (range == MoodTrendRange.days30) {
    var day = DateTime(axisStart.year, axisStart.month, axisStart.day + 3);
    while (!day.isAfter(end)) {
      if (day.day == 1 || day.day == 8 || day.day == 15 || day.day == 22) {
        ticks.add(TimeChartTick(date: day, label: _monthDay(day)));
      }
      day = DateTime(day.year, day.month, day.day + 7);
    }
    if (ticks.isEmpty || ticks.last.date != end) {
      ticks.add(TimeChartTick(date: end, label: _monthDay(end)));
    }
    return ticks;
  }

  var cursor = DateTime(axisStart.year, axisStart.month, 1);
  while (!cursor.isAfter(end)) {
    ticks.add(
      TimeChartTick(
        date: cursor,
        label: cursor.month == 1
            ? _months[cursor.month - 1]
            : _months[cursor.month - 1],
      ),
    );
    cursor = DateTime(
      cursor.year,
      cursor.month + (range == MoodTrendRange.year1 ? 2 : 1),
      1,
    );
  }
  if (ticks.isEmpty) {
    ticks.add(TimeChartTick(date: end, label: _monthDay(end)));
  }
  return ticks;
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
