import 'package:material_ui/material_ui.dart';

/// Minimum width for the desktop (expanded) layout.
///
/// Layout is desktop when [width] is strictly greater than this value.
const double kDesktopLayoutMinWidth = 600;

/// Minimum width of the desktop Journaling Goal pane for two columns.
///
/// The pane is two columns when [width] is at least this value.
const double kDesktopGoalTwoColumnMinWidth = 720;

/// Maximum content width of the desktop two-column Journaling Goal layout.
const double kDesktopGoalMaxWidth = 1180;

bool desktopLayoutForWidth(double width) => width > kDesktopLayoutMinWidth;

bool desktopLayoutFor(BuildContext context) =>
    desktopLayoutForWidth(MediaQuery.sizeOf(context).width);

bool desktopGoalTwoColumnForWidth(double width) =>
    width >= kDesktopGoalTwoColumnMinWidth;
