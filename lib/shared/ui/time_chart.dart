import 'dart:math' as math;

import 'package:hypomnema/core/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

class TimeChartPoint {
  const TimeChartPoint({required this.date, required this.value});

  final DateTime date;
  final double value;
}

class TimeChartTick {
  const TimeChartTick({required this.date, required this.label});

  final DateTime date;
  final String label;
}

class TimeChartTargetValue {
  const TimeChartTargetValue({required this.value, required this.label});

  final double value;
  final String label;
}

class TimeChartTargetDate {
  const TimeChartTargetDate({required this.date, required this.label});

  final DateTime date;
  final String label;
}

typedef TimeChartYTickLabel = String Function(double value);

typedef TimeChartPointBuilder = Widget Function(
  BuildContext context,
  TimeChartPoint point,
);

typedef TimeChartYTickWidgetBuilder = Widget Function(
  BuildContext context,
  double tick,
);

/// Calendar-time line chart with optional pinned [y-axis], horizontal scroll,
/// Today marker, and optional target lines.
class TimeChart extends StatefulWidget {
  const TimeChart({
    super.key,
    required this.axisStart,
    required this.axisEnd,
    required this.points,
    required this.connectToNext,
    required this.yMin,
    required this.yMax,
    required this.yTicks,
    required this.xTicks,
    this.today,
    this.targetValue,
    this.targetDate,
    this.height = 280,
    this.pixelsPerDay,
    this.pinYAxis = false,
    this.yTickLabel,
    this.pointBuilder,
    this.pointSize = kTimeChartDefaultPointSize,
    this.semanticsLabel = 'Chart',
    this.chartPaintKey,
    this.pinnedYAxis,
    this.yTickWidget,
    this.seriesColor,
  });

  final DateTime axisStart;
  final DateTime axisEnd;
  final List<TimeChartPoint> points;
  final List<bool> connectToNext;
  final double yMin;
  final double yMax;
  final List<double> yTicks;
  final List<TimeChartTick> xTicks;
  final DateTime? today;
  final TimeChartTargetValue? targetValue;
  final TimeChartTargetDate? targetDate;
  final double height;
  final double? pixelsPerDay;
  final bool pinYAxis;
  final TimeChartYTickLabel? yTickLabel;
  final TimeChartPointBuilder? pointBuilder;
  final double pointSize;
  final String semanticsLabel;
  final Key? chartPaintKey;
  final Widget? pinnedYAxis;
  final TimeChartYTickWidgetBuilder? yTickWidget;
  final Color? seriesColor;

  @override
  State<TimeChart> createState() => _TimeChartState();
}

class _TimeChartState extends State<TimeChart> {
  final ScrollController _scrollController = ScrollController();
  var _scrolledToEnd = false;

  @override
  void didUpdateWidget(covariant TimeChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.axisStart != widget.axisStart ||
        oldWidget.axisEnd != widget.axisEnd ||
        oldWidget.pixelsPerDay != widget.pixelsPerDay) {
      _scrolledToEnd = false;
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openAtRecentEnd() {
    if (_scrolledToEnd || !_scrollController.hasClients) {
      return;
    }
    final extent = _scrollController.position.maxScrollExtent;
    if (extent > 0) {
      _scrollController.jumpTo(extent);
    }
    _scrolledToEnd = true;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.pinYAxis) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final yAxisWidth = widget.pinnedYAxis != null
              ? 30.0
              : kTimeChartYAxisWidth;
          final viewportWidth = constraints.maxWidth - yAxisWidth;
          final plotWidth = _plotWidth(viewportWidth);
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _openAtRecentEnd(),
          );
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: yAxisWidth,
                child:
                    widget.pinnedYAxis ??
                    _TimeChartYAxis(
                      height: widget.height,
                      yMin: widget.yMin,
                      yMax: widget.yMax,
                      yTicks: widget.yTicks,
                      yTickLabel: widget.yTickLabel,
                    ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _scrollController,
                  scrollDirection: Axis.horizontal,
                  child: _TimeChartPlot(
                    width: plotWidth,
                    height: widget.height,
                    drawYAxisLabels: false,
                    plotMarginLeft: widget.pinnedYAxis != null ? 0 : null,
                    axisStart: widget.axisStart,
                    axisEnd: widget.axisEnd,
                    points: widget.points,
                    connectToNext: widget.connectToNext,
                    yMin: widget.yMin,
                    yMax: widget.yMax,
                    yTicks: widget.yTicks,
                    xTicks: widget.xTicks,
                    today: widget.today,
                    targetValue: widget.targetValue,
                    targetDate: widget.targetDate,
                    yTickLabel: widget.yTickLabel,
                    pointBuilder: widget.pointBuilder,
                    pointSize: widget.pointSize,
                    semanticsLabel: widget.semanticsLabel,
                    chartPaintKey: widget.chartPaintKey,
                    yTickWidget: widget.yTickWidget,
                    seriesColor: widget.seriesColor,
                  ),
                ),
              ),
            ],
          );
        },
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return _TimeChartPlot(
          width: constraints.maxWidth,
          height: widget.height,
          drawYAxisLabels: true,
          yTickWidget: widget.yTickWidget,
          axisStart: widget.axisStart,
          axisEnd: widget.axisEnd,
          points: widget.points,
          connectToNext: widget.connectToNext,
          yMin: widget.yMin,
          yMax: widget.yMax,
          yTicks: widget.yTicks,
          xTicks: widget.xTicks,
          today: widget.today,
          targetValue: widget.targetValue,
          targetDate: widget.targetDate,
          yTickLabel: widget.yTickLabel,
          pointBuilder: widget.pointBuilder,
          pointSize: widget.pointSize,
          semanticsLabel: widget.semanticsLabel,
          chartPaintKey: widget.chartPaintKey,
          seriesColor: widget.seriesColor,
        );
      },
    );
  }

  double _plotWidth(double viewportWidth) {
    final pixelsPerDay = widget.pixelsPerDay;
    if (pixelsPerDay == null) {
      return math.max(viewportWidth, 1);
    }
    final daySpan = _calendarDay(widget.axisEnd)
        .difference(_calendarDay(widget.axisStart))
        .inDays;
    final plotSpan =
        daySpan * pixelsPerDay + kTimeChartMarginLeft + kTimeChartMarginRight;
    return math.max(plotSpan, viewportWidth);
  }
}

const kTimeChartYAxisWidth = 52.0;
const kTimeChartMarginLeft = 52.0;
const kTimeChartPlotMarginLeftUnlabeled = 12.0;

double _resolvePlotMarginLeft({
  required bool drawYAxisLabels,
  double? plotMarginLeft,
}) {
  if (plotMarginLeft != null) {
    return plotMarginLeft;
  }
  return drawYAxisLabels
      ? kTimeChartMarginLeft
      : kTimeChartPlotMarginLeftUnlabeled;
}

const kTimeChartMarginRight = 24.0;
const kTimeChartMarginTop = 18.0;
const kTimeChartMarginBottom = 30.0;
const kTimeChartDefaultPointRadius = 4.0;
const kTimeChartDefaultPointSize = kTimeChartDefaultPointRadius * 2;
const kTimeChartMoodPointSize = 16.0;

class TimeChartPlotBounds {
  const TimeChartPlotBounds({
    required this.left,
    required this.right,
    required this.top,
    required this.bottom,
    required this.width,
    required this.height,
  });

  final double left;
  final double right;
  final double top;
  final double bottom;
  final double width;
  final double height;
}

class _TimeChartYAxis extends StatelessWidget {
  const _TimeChartYAxis({
    required this.height,
    required this.yMin,
    required this.yMax,
    required this.yTicks,
    required this.yTickLabel,
  });

  final double height;
  final double yMin;
  final double yMax;
  final List<double> yTicks;
  final TimeChartYTickLabel? yTickLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final label = yTickLabel ?? (value) => _formatTick(value);
    return SizedBox(
      width: kTimeChartYAxisWidth,
      height: height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final tick in yTicks)
            Positioned(
              left: 0,
              right: 0,
              top: _yForValue(tick, height, yMin, yMax) - 8,
              child: Text(
                label(tick),
                textAlign: TextAlign.right,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeChartPlot extends StatelessWidget {
  const _TimeChartPlot({
    required this.width,
    required this.height,
    required this.drawYAxisLabels,
    this.plotMarginLeft,
    required this.axisStart,
    required this.axisEnd,
    required this.points,
    required this.connectToNext,
    required this.yMin,
    required this.yMax,
    required this.yTicks,
    required this.xTicks,
    required this.today,
    required this.targetValue,
    required this.targetDate,
    required this.yTickLabel,
    required this.pointBuilder,
    required this.pointSize,
    required this.semanticsLabel,
    required this.chartPaintKey,
    this.yTickWidget,
    this.seriesColor,
  });

  final double width;
  final double height;
  final bool drawYAxisLabels;
  final double? plotMarginLeft;
  final DateTime axisStart;
  final DateTime axisEnd;
  final List<TimeChartPoint> points;
  final List<bool> connectToNext;
  final double yMin;
  final double yMax;
  final List<double> yTicks;
  final List<TimeChartTick> xTicks;
  final DateTime? today;
  final TimeChartTargetValue? targetValue;
  final TimeChartTargetDate? targetDate;
  final TimeChartYTickLabel? yTickLabel;
  final TimeChartPointBuilder? pointBuilder;
  final double pointSize;
  final String semanticsLabel;
  final Key? chartPaintKey;
  final TimeChartYTickWidgetBuilder? yTickWidget;
  final Color? seriesColor;

  @override
  Widget build(BuildContext context) {
    final indexed = <({TimeChartPoint point, int index})>[
      for (var index = 0; index < points.length; index++)
        (point: points[index], index: index),
    ]..sort((a, b) => a.point.date.compareTo(b.point.date));
    final sorted = [for (final entry in indexed) entry.point];
    final sortedConnect = <bool>[
      for (var sortedIndex = 0; sortedIndex < indexed.length - 1; sortedIndex++)
        _connectsSortedPoints(
          leftIndex: indexed[sortedIndex].index,
          rightIndex: indexed[sortedIndex + 1].index,
          connectToNext: connectToNext,
        ),
    ];

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.extension<AppColors>();
    final plotBounds = _plotBounds(width);

    return Semantics(
      label: semanticsLabel,
      child: SizedBox(
        width: width,
        height: height,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              key: chartPaintKey,
              size: Size(width, height),
              painter: TimeChartPainter(
                axisStart: axisStart,
                axisEnd: axisEnd,
                points: sorted,
                connectToNext: sortedConnect,
                yMin: yMin,
                yMax: yMax,
                yTicks: yTicks,
                today: today,
                targetValue: targetValue,
                targetDate: targetDate,
                plotMarginLeft: _resolvePlotMarginLeft(
                  drawYAxisLabels: drawYAxisLabels,
                  plotMarginLeft: plotMarginLeft,
                ),
                colorScheme: colorScheme,
                appColors: appColors,
                seriesColor: seriesColor ?? colorScheme.primary,
              ),
            ),
            ..._axisLabels(context, plotBounds),
            for (var index = 0; index < sorted.length; index++)
              _positionedPoint(context, sorted[index], width, plotBounds),
          ],
        ),
      ),
    );
  }

  TimeChartPlotBounds _plotBounds(double plotWidth) {
    return TimeChartPlotBounds(
      left: _resolvePlotMarginLeft(
        drawYAxisLabels: drawYAxisLabels,
        plotMarginLeft: plotMarginLeft,
      ),
      right: plotWidth - kTimeChartMarginRight,
      top: kTimeChartMarginTop,
      bottom: height - kTimeChartMarginBottom,
      width: plotWidth,
      height: height,
    );
  }

  List<Widget> _axisLabels(BuildContext context, TimeChartPlotBounds bounds) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appColors = theme.extension<AppColors>();
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    final targetStyle = labelStyle?.copyWith(
      fontWeight: FontWeight.w600,
      color: appColors?.success ?? colorScheme.primary,
    );
    final yLabel = yTickLabel ?? (value) => _formatTick(value);
    final labels = <Widget>[];

    if (drawYAxisLabels) {
      for (final tick in yTicks) {
        final y = _yForValue(tick, height, yMin, yMax);
        if (yTickWidget != null) {
          labels.add(
            Positioned(
              left: kTimeChartMarginLeft - 30,
              top: y - 9,
              child: yTickWidget!(context, tick),
            ),
          );
        } else {
          labels.add(
            Positioned(
              left: 0,
              top: y - 8,
              width: kTimeChartMarginLeft - 8,
              child: Text(
                yLabel(tick),
                textAlign: TextAlign.right,
                style: labelStyle,
              ),
            ),
          );
        }
      }
    }

    for (final tick in xTicks) {
      final x = _xForDate(
        tick.date,
        bounds.width,
        axisStart,
        axisEnd,
        plotLeft: bounds.left,
        plotRight: bounds.right,
      );
      labels.add(
        Positioned(
          left: x - 24,
          top: bounds.bottom + 4,
          width: 48,
          child: Text(
            tick.label,
            textAlign: TextAlign.center,
            style: labelStyle,
          ),
        ),
      );
    }

    if (targetValue != null) {
      final y = _yForValue(targetValue!.value, height, yMin, yMax);
      labels.add(
        Positioned(
          left: bounds.left + 6,
          top: y - 18,
          child: Text(targetValue!.label, style: targetStyle),
        ),
      );
    }

    if (targetDate != null) {
      final x = _xForDate(
        targetDate!.date,
        bounds.width,
        axisStart,
        axisEnd,
        plotLeft: bounds.left,
        plotRight: bounds.right,
      );
      labels.add(
        Positioned(
          left: x - 52,
          top: bounds.top + 2,
          width: 50,
          child: Text(
            targetDate!.label,
            textAlign: TextAlign.right,
            style: targetStyle,
          ),
        ),
      );
    }

    if (today != null) {
      final x = _xForDate(
        today!,
        bounds.width,
        axisStart,
        axisEnd,
        plotLeft: bounds.left,
        plotRight: bounds.right,
      );
      labels.add(
        Positioned(
          left: x - 28,
          top: bounds.top - 18,
          width: 56,
          child: Text('Today', textAlign: TextAlign.center, style: labelStyle),
        ),
      );
    }

    return labels;
  }

  Widget _positionedPoint(
    BuildContext context,
    TimeChartPoint point,
    double plotWidth,
    TimeChartPlotBounds bounds,
  ) {
    final offset = _offsetForPoint(
      point,
      Size(plotWidth, height),
      axisStart,
      axisEnd,
      yMin,
      yMax,
      plotLeft: bounds.left,
      plotRight: bounds.right,
    );
    final child =
        pointBuilder?.call(context, point) ??
        _DefaultPoint(colorScheme: Theme.of(context).colorScheme);
    final half = pointSize / 2;
    return Positioned(
      left: offset.dx - half,
      top: offset.dy - half,
      width: pointSize,
      height: pointSize,
      child: child,
    );
  }
}

class _DefaultPoint extends StatelessWidget {
  const _DefaultPoint({required this.colorScheme});

  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colorScheme.surface,
        border: Border.all(color: colorScheme.primary, width: 2.5),
      ),
    );
  }
}

class TimeChartPainter extends CustomPainter {
  TimeChartPainter({
    required this.axisStart,
    required this.axisEnd,
    required this.points,
    required this.connectToNext,
    required this.yMin,
    required this.yMax,
    required this.yTicks,
    required this.today,
    required this.targetValue,
    required this.targetDate,
    required this.plotMarginLeft,
    required this.colorScheme,
    required this.appColors,
    required this.seriesColor,
  });

  final DateTime axisStart;
  final DateTime axisEnd;
  final List<TimeChartPoint> points;
  final List<bool> connectToNext;
  final double yMin;
  final double yMax;
  final List<double> yTicks;
  final DateTime? today;
  final TimeChartTargetValue? targetValue;
  final TimeChartTargetDate? targetDate;
  final double plotMarginLeft;
  final ColorScheme colorScheme;
  final AppColors? appColors;
  final Color seriesColor;

  int lineSegmentCount = 0;

  @override
  void paint(Canvas canvas, Size size) {
    lineSegmentCount = 0;
    final plotLeft = plotMarginLeft;
    final plotRight = size.width - kTimeChartMarginRight;
    final plotTop = kTimeChartMarginTop;
    final plotBottom = size.height - kTimeChartMarginBottom;

    final gridPaint = Paint()
      ..color = colorScheme.outlineVariant
      ..strokeWidth = 1;
    for (final tick in yTicks) {
      final y = _yForValue(tick, size.height, yMin, yMax);
      canvas.drawLine(Offset(plotLeft, y), Offset(plotRight, y), gridPaint);
    }

    final success = appColors?.success ?? colorScheme.primary;
    if (targetValue != null) {
      final y = _yForValue(targetValue!.value, size.height, yMin, yMax);
      final paint = Paint()
        ..color = success
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      _drawDashedLine(
        canvas,
        Offset(plotLeft, y),
        Offset(plotRight, y),
        paint,
        dash: 6,
        gap: 4,
      );
    }
    if (targetDate != null) {
      final x = _xForDate(
        targetDate!.date,
        size.width,
        axisStart,
        axisEnd,
        plotLeft: plotLeft,
        plotRight: plotRight,
      );
      final paint = Paint()
        ..color = success
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      _drawDashedLine(
        canvas,
        Offset(x, plotTop),
        Offset(x, plotBottom),
        paint,
        dash: 6,
        gap: 4,
      );
    }
    if (today != null) {
      final x = _xForDate(
        today!,
        size.width,
        axisStart,
        axisEnd,
        plotLeft: plotLeft,
        plotRight: plotRight,
      );
      final paint = Paint()
        ..color = colorScheme.outline
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      _drawDashedLine(
        canvas,
        Offset(x, plotTop),
        Offset(x, plotBottom),
        paint,
        dash: 2,
        gap: 3,
      );
    }

    _paintSeries(canvas, size, plotLeft, plotRight);
  }

  void _paintSeries(
    Canvas canvas,
    Size size,
    double plotLeft,
    double plotRight,
  ) {
    if (points.length < 2) {
      return;
    }
    final paint = Paint()
      ..color = seriesColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < points.length - 1; index++) {
      if (index >= connectToNext.length || !connectToNext[index]) {
        continue;
      }
      lineSegmentCount++;
      final start = _offsetForPoint(
        points[index],
        size,
        axisStart,
        axisEnd,
        yMin,
        yMax,
        plotLeft: plotLeft,
        plotRight: plotRight,
      );
      final end = _offsetForPoint(
        points[index + 1],
        size,
        axisStart,
        axisEnd,
        yMin,
        yMax,
        plotLeft: plotLeft,
        plotRight: plotRight,
      );
      canvas.drawLine(start, end, paint);
    }
  }

  @override
  bool shouldRepaint(covariant TimeChartPainter oldDelegate) {
    return axisStart != oldDelegate.axisStart ||
        axisEnd != oldDelegate.axisEnd ||
        points != oldDelegate.points ||
        connectToNext != oldDelegate.connectToNext ||
        yMin != oldDelegate.yMin ||
        yMax != oldDelegate.yMax ||
        today != oldDelegate.today ||
        targetValue != oldDelegate.targetValue ||
        targetDate != oldDelegate.targetDate ||
        plotMarginLeft != oldDelegate.plotMarginLeft ||
        colorScheme != oldDelegate.colorScheme ||
        seriesColor != oldDelegate.seriesColor;
  }
}

Offset _offsetForPoint(
  TimeChartPoint point,
  Size size,
  DateTime axisStart,
  DateTime axisEnd,
  double yMin,
  double yMax, {
  double? plotLeft,
  double? plotRight,
}) {
  return Offset(
    _xForDate(
      point.date,
      size.width,
      axisStart,
      axisEnd,
      plotLeft: plotLeft ?? kTimeChartMarginLeft,
      plotRight: plotRight,
    ),
    _yForValue(point.value, size.height, yMin, yMax),
  );
}

double _xForDate(
  DateTime date,
  double width,
  DateTime axisStart,
  DateTime axisEnd, {
  double plotLeft = kTimeChartMarginLeft,
  double? plotRight,
}) {
  final right = plotRight ?? width - kTimeChartMarginRight;
  final start = _calendarDay(axisStart).millisecondsSinceEpoch;
  final end = _calendarDay(axisEnd).millisecondsSinceEpoch;
  final value = _calendarDay(date).millisecondsSinceEpoch;
  if (end == start) {
    return plotLeft;
  }
  final t = (value - start) / (end - start);
  return plotLeft + t * (right - plotLeft);
}

double _yForValue(double value, double height, double yMin, double yMax) {
  final plotTop = kTimeChartMarginTop;
  final plotBottom = height - kTimeChartMarginBottom;
  return plotTop + (yMax - value) / (yMax - yMin) * (plotBottom - plotTop);
}

DateTime _calendarDay(DateTime value) {
  return DateTime(value.year, value.month, value.day);
}

String _formatTick(double value) {
  if (value == value.roundToDouble()) {
    return value.round().toString();
  }
  return value.toString();
}

bool _connectsSortedPoints({
  required int leftIndex,
  required int rightIndex,
  required List<bool> connectToNext,
}) {
  return rightIndex == leftIndex + 1 &&
      leftIndex >= 0 &&
      leftIndex < connectToNext.length &&
      connectToNext[leftIndex];
}

void _drawDashedLine(
  Canvas canvas,
  Offset start,
  Offset end,
  Paint paint, {
  required double dash,
  required double gap,
}) {
  final delta = end - start;
  final length = delta.distance;
  if (length == 0) {
    return;
  }
  final direction = Offset(delta.dx / length, delta.dy / length);
  var drawn = 0.0;
  while (drawn < length) {
    final segment = math.min(dash, length - drawn);
    final segmentStart = start + direction * drawn;
    final segmentEnd = start + direction * (drawn + segment);
    canvas.drawLine(segmentStart, segmentEnd, paint);
    drawn += dash + gap;
  }
}
