
class PHMP {
  final double point;
  final int hour;
  final int minute;
  final String period;

  const PHMP({
    required this.point,
    required this.hour,
    required this.minute,
    required this.period,
  });

  Map<String, Object?> toMap(int stoneId, int dayIndex) {
    return {
      'stone_id': stoneId,
      'day_index': dayIndex,
      'point': point,
      'hour': hour,
      'minute': minute,
      'period': period,
    };
  }

  factory PHMP.fromMap(Map<String, Object?> map) {
    return PHMP(
      point: (map['point'] as num).toDouble(),
      hour: map['hour'] as int,
      minute: map['minute'] as int,
      period: map['period'] as String,
    );
  }
}

class StoneItem {
  final int stoneId;
  final String work;
  final Map<int, PHMP> day_point_time_period;

  bool isCompleted;

  StoneItem({
    required this.stoneId,
    required this.work,
    required this.day_point_time_period,
    this.isCompleted = false,
  });

  PHMP? getDayData(int dayIndex) {
    return day_point_time_period[dayIndex];
  }

  double? getPoints(int dayIndex) {
    return getDayData(dayIndex)?.point;
  }

  int getTimeInMinutes(PHMP data) {
    int hour24 = data.hour % 12;

    if (data.period.toUpperCase() == 'PM') {
      hour24 += 12;
    }

    return hour24 * 60 + data.minute;
  }

  String formatTime(PHMP data) {
    final minute = data.minute.toString().padLeft(2, '0');
    return '${data.hour}:$minute ${data.period}';
  }

  PHMP? getScheduleForDay(int dayIndex) {
    return day_point_time_period[dayIndex] ??
        day_point_time_period[0];
  }

  DateTime? getNextSchedule(int todayDayIndex, DateTime now) {
    for (int offset = 0; offset < 7; offset++) {
      final dayIndex = ((todayDayIndex - 1 + offset) % 7) + 1;

      final data = getScheduleForDay(dayIndex);

      if (data == null) continue;

      final timeInMinutes = getTimeInMinutes(data);

      final scheduledDate = DateTime(
        now.year,
        now.month,
        now.day + offset,
        timeInMinutes ~/ 60,
        timeInMinutes % 60,
      );

      if (!scheduledDate.isBefore(now)) {
        return scheduledDate;
      }
    }

    return null;
  }

  PHMP? getNextScheduleData(int todayDayIndex, DateTime now) {
    final nextDate = getNextSchedule(todayDayIndex, now);

    if (nextDate == null) return null;

    final offset = DateTime(
      nextDate.year,
      nextDate.month,
      nextDate.day,
    ).difference(
      DateTime(now.year, now.month, now.day),
    ).inDays;

    final dayIndex = ((todayDayIndex - 1 + offset) % 7) + 1;

    return getScheduleForDay(dayIndex);
  }

  String getFormattedNextTime(int todayDayIndex, DateTime now) {
    final nextDate = getNextSchedule(todayDayIndex, now);

    if (nextDate == null) return 'No schedule available';

    final data = getNextScheduleData(todayDayIndex, now);

    if (data == null) return 'No schedule available';

    final difference = DateTime(
      nextDate.year,
      nextDate.month,
      nextDate.day,
    ).difference(
      DateTime(now.year, now.month, now.day),
    ).inDays;

    String dayText;

    if (difference == 0) {
      dayText = 'Today';
    } else if (difference == 1) {
      dayText = 'Tomorrow';
    } else {
      dayText = [
        'Sunday',
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
      ][nextDate.weekday % 7];
    }

    return '$dayText • ${formatTime(data)}';
  }

  String getRemainingTime(int todayDayIndex, DateTime now) {
    final nextDate = getNextSchedule(todayDayIndex, now);

    if (nextDate == null) return 'No schedule available';

    final difference = nextDate.difference(now);

    if (difference.inDays >= 1) {
      return '${difference.inDays} days left';
    }

    if (difference.inHours >= 1) {
      return '${difference.inHours} hours left';
    }

    if (difference.inMinutes >= 1) {
      return '${difference.inMinutes} minutes left';
    }

    return 'Starting now';
  }
}
