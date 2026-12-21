import 'package:hypomnema/features/goals/domain/calendar_period.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal.dart';
import 'package:hypomnema/features/goals/domain/journaling_goal_history.dart';

/// Preview copy for a pending journaling-goal count or period change.
String journalingGoalChangePreview({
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
    final leftover = journalingGoalLeftoverRange(
      changeDate: today,
      oldPeriodKind: goal.period,
      newPeriodKind: period,
      goalStartDate: goal.startDate,
      settingStart: journalingGoalSettingStart(goal),
    );
    if (leftover != null) {
      sentences.add(
        '${_rangeLabel(leftover.startDate, leftover.endDate, local.year, desktop)} stays as an interrupted ${_periodWord(goal.period)}.',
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
  final interrupted = journalingGoalInterruptedRange(
    changeDate: today,
    oldPeriodKind: goal.period,
    goalStartDate: goal.startDate,
    settingStart: journalingGoalSettingStart(goal),
  );
  if (interrupted != null) {
    sentences.add(
      '${_rangeLabel(interrupted.startDate, interrupted.endDate, local.year, desktop)} stays in history as interrupted.',
    );
  }
  return sentences.join(' ');
}

int _periodRank(JournalingPeriod period) {
  return switch (period) {
    JournalingPeriod.day => 0,
    JournalingPeriod.week => 1,
    JournalingPeriod.month => 2,
  };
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
      'the week of ${_previewMonthDay(_previewDate(_calendarWeekStart(today)), today.year)}',
    JournalingPeriod.month => _monthName(today.month),
  };
}

DateTime _calendarWeekStart(DateTime today) {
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
