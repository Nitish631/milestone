
class GoalItem {
  final int? goalId;
  final String goal;
  final DateTime reminderDate;
  final double points;
  bool isCompleted;
  bool forEveryYear;

  GoalItem({
    this.goalId,
    required this.goal,
    required this.reminderDate,
    required this.points,
    this.isCompleted = false,
    this.forEveryYear = false,
  });

  String get formattedDate {
    return '${reminderDate.day.toString().padLeft(2, '0')}/'
        '${reminderDate.month.toString().padLeft(2, '0')}/'
        '${reminderDate.year}';
  }

  String get remainingTime {
    final now = DateTime.now();
    final difference = reminderDate.difference(now);

    if (difference.isNegative) {
      return 'Expired';
    }

    final days = difference.inDays;
    final hours = difference.inHours;
    final minutes = difference.inMinutes;

    if (days >= 1) {
      return '$days days left';
    }

    if (hours >= 1) {
      return '$hours hours left';
    }

    return '$minutes minutes left';
  }

  Map<String, Object?> toMap() {
    return {
      'goal_id': goalId,
      'goal': goal,
      'reminder_date': reminderDate.toIso8601String(),
      'points': points,
      'is_completed': isCompleted ? 1 : 0,
      'every_year': forEveryYear ? 1 : 0,
    };
  }

  factory GoalItem.fromMap(Map<String, Object?> map) {
    return GoalItem(
      goalId: map['goal_id'] as int?,
      goal: map['goal'] as String,
      reminderDate: DateTime.parse(
        map['reminder_date'] as String,
      ),
      points: (map['points'] as num).toDouble(),
      isCompleted: (map['is_completed'] as int) == 1,
      forEveryYear: (map['every_year'] as int? ?? 0) == 1,
    );
  }
}
