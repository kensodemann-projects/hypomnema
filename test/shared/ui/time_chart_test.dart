import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:hypomnema/shared/ui/time_chart.dart';
import 'package:material_ui/material_ui.dart';

const _chartKey = Key('time-chart-paint');

TimeChart _chart({
  required List<TimeChartPoint> points,
  required List<bool> connectToNext,
  DateTime? today,
  TimeChartTargetValue? targetValue,
  TimeChartTargetDate? targetDate,
  bool pinYAxis = false,
  double? pixelsPerDay,
  List<TimeChartTick>? xTicks,
}) {
  return TimeChart(
    chartPaintKey: _chartKey,
    axisStart: DateTime(2026, 1, 1),
    axisEnd: DateTime(2026, 1, 31),
    points: points,
    connectToNext: connectToNext,
    yMin: 0.5,
    yMax: 5.5,
    yTicks: const [1, 2, 3, 4, 5],
    xTicks: xTicks ?? [TimeChartTick(date: DateTime(2026, 1, 1), label: 'Jan')],
    today: today,
    targetValue: targetValue,
    targetDate: targetDate,
    pinYAxis: pinYAxis,
    pixelsPerDay: pixelsPerDay,
    height: 200,
    yTickLabel: (value) => value.round().toString(),
  );
}

Future<void> _pumpChart(
  WidgetTester tester,
  TimeChart chart, {
  required double width,
}) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SizedBox(width: width, child: chart),
      ),
    ),
  );
}

TimeChartPainter _painter(WidgetTester tester) {
  final renderObject = tester.renderObject<RenderCustomPaint>(
    find.byKey(_chartKey),
  );
  return renderObject.painter! as TimeChartPainter;
}

void main() {
  final points = [
    TimeChartPoint(date: DateTime(2026, 1, 5), value: 2),
    TimeChartPoint(date: DateTime(2026, 1, 20), value: 4),
  ];

  testWidgets(
    'Given a Today date, when the chart builds, then Today is labeled on the plot',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(
          points: points,
          connectToNext: const [false, false],
          today: DateTime(2026, 1, 15),
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(find.text('Today'), findsOneWidget);
    },
  );

  testWidgets(
    'Given connectToNext is false between two points, when the chart paints, then it draws no line segment',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(points: points, connectToNext: const [false, false]),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(_painter(tester).lineSegmentCount, 0);
    },
  );

  testWidgets(
    'Given connectToNext is true between two points, when the chart paints, then it draws one line segment',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(points: points, connectToNext: const [true, false]),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(_painter(tester).lineSegmentCount, 1);
    },
  );

  testWidgets(
    'Given target value and date lines, when the chart builds, then both labels appear',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(
          points: [TimeChartPoint(date: DateTime(2026, 1, 5), value: 3)],
          connectToNext: const [false],
          targetValue: const TimeChartTargetValue(value: 3, label: 'Target 3'),
          targetDate: TimeChartTargetDate(
            date: DateTime(2026, 1, 25),
            label: 'Jan 25',
          ),
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(find.text('Target 3'), findsOneWidget);
      expect(find.text('Jan 25'), findsOneWidget);
    },
  );

  testWidgets(
    'Given no target lines, when the chart builds, then target labels are absent',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(
          points: [TimeChartPoint(date: DateTime(2026, 1, 5), value: 3)],
          connectToNext: const [false],
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(find.text('Target 3'), findsNothing);
      expect(find.text('Jan 25'), findsNothing);
    },
  );

  testWidgets(
    'Given x-axis ticks, when the chart builds, then tick labels render',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(
          points: [TimeChartPoint(date: DateTime(2026, 1, 5), value: 3)],
          connectToNext: const [false],
          xTicks: [
            TimeChartTick(date: DateTime(2026, 1, 1), label: 'Jan'),
            TimeChartTick(date: DateTime(2026, 1, 15), label: 'Mid'),
          ],
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(find.text('Jan'), findsOneWidget);
      expect(find.text('Mid'), findsOneWidget);
    },
  );

  testWidgets(
    'Given a custom pinned y-axis, when the chart paints, then the plot hugs the axis column',
    (tester) async {
      await _pumpChart(
        tester,
        TimeChart(
          chartPaintKey: _chartKey,
          axisStart: DateTime(2026, 1, 1),
          axisEnd: DateTime(2026, 1, 31),
          points: points,
          connectToNext: const [false, false],
          yMin: 0.5,
          yMax: 5.5,
          yTicks: const [1, 2, 3, 4, 5],
          xTicks: [TimeChartTick(date: DateTime(2026, 1, 1), label: 'Jan')],
          pinYAxis: true,
          pinnedYAxis: const SizedBox.shrink(),
          height: 200,
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(_painter(tester).plotMarginLeft, 0);
    },
  );

  testWidgets(
    'Given a plot wider than the viewport with a pinned axis, when the chart opens, then horizontal scroll starts at the recent end',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(
          points: [
            TimeChartPoint(date: DateTime(2026, 1, 5), value: 2),
            TimeChartPoint(date: DateTime(2026, 1, 25), value: 4),
          ],
          connectToNext: const [true, false],
          pinYAxis: true,
          pixelsPerDay: 24,
        ),
        width: 260,
      );
      await tester.pumpAndSettle();

      final scrollable = tester.widget<Scrollable>(
        find.descendant(
          of: find.byType(TimeChart),
          matching: find.byType(Scrollable),
        ),
      );
      final position = scrollable.controller!.position;
      expect(position.maxScrollExtent, greaterThan(0));
      expect(position.pixels, position.maxScrollExtent);
    },
  );

  testWidgets(
    'Given a point builder, when the chart builds, then it uses the supplied child for each point',
    (tester) async {
      await _pumpChart(
        tester,
        TimeChart(
          axisStart: DateTime(2026, 1, 1),
          axisEnd: DateTime(2026, 1, 31),
          points: [TimeChartPoint(date: DateTime(2026, 1, 5), value: 3)],
          connectToNext: const [false],
          yMin: 1,
          yMax: 5,
          yTicks: const [3],
          xTicks: const [],
          height: 200,
          pointBuilder: (context, point) {
            return Text('mood ${point.value.round()}');
          },
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(find.text('mood 3'), findsOneWidget);
    },
  );

  testWidgets(
    'Given no series color, when the chart paints, then the series uses primary',
    (tester) async {
      await _pumpChart(
        tester,
        _chart(points: points, connectToNext: const [true, false]),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(_painter(tester).seriesColor, AppTheme.light.colorScheme.primary);
    },
  );

  testWidgets(
    'Given a series color, when the chart paints, then the series uses that color',
    (tester) async {
      await _pumpChart(
        tester,
        TimeChart(
          chartPaintKey: _chartKey,
          axisStart: DateTime(2026, 1, 1),
          axisEnd: DateTime(2026, 1, 31),
          points: points,
          connectToNext: const [true, false],
          yMin: 0.5,
          yMax: 5.5,
          yTicks: const [1, 2, 3, 4, 5],
          xTicks: [TimeChartTick(date: DateTime(2026, 1, 1), label: 'Jan')],
          height: 200,
          seriesColor: AppTheme.light.colorScheme.outline,
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      expect(_painter(tester).seriesColor, AppTheme.light.colorScheme.outline);
    },
  );

  testWidgets(
    'Given a custom pointSize, when the chart builds, then each point gets that layout box',
    (tester) async {
      const marker = Key('chart-point-marker');
      await _pumpChart(
        tester,
        TimeChart(
          axisStart: DateTime(2026, 1, 1),
          axisEnd: DateTime(2026, 1, 31),
          points: [TimeChartPoint(date: DateTime(2026, 1, 5), value: 3)],
          connectToNext: const [false],
          yMin: 1,
          yMax: 5,
          yTicks: const [3],
          xTicks: const [],
          height: 200,
          pointSize: kTimeChartMoodPointSize,
          pointBuilder: (context, point) {
            return const SizedBox(
              key: marker,
              width: kTimeChartMoodPointSize,
              height: kTimeChartMoodPointSize,
            );
          },
        ),
        width: 600,
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(find.byKey(marker));
      expect(size.width, kTimeChartMoodPointSize);
      expect(size.height, kTimeChartMoodPointSize);
    },
  );
}
