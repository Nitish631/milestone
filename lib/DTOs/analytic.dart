
class Analytics {
  final int routineId;
  final DateTime date;
  final double totalPoint;
  final double totalGainedPoint;
  final int totalStone;
  final int totalStoneCompleted;
  final String day;

  const Analytics({
    required this.routineId,
    required this.date,
    required this.totalPoint,
    required this.totalGainedPoint,
    required this.totalStone,
    required this.totalStoneCompleted,
    required this.day,
  });

  Map<String, Object?> toMap() {
    final dateString =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    return {
      'routine_id': routineId,
      'date': dateString,
      'total_point': totalPoint,
      'total_gained_point': totalGainedPoint,
      'total_stone': totalStone,
      'total_stone_completed': totalStoneCompleted,
      'day': day,
    };
  }

  factory Analytics.fromMap(Map<String, Object?> map) {
    return Analytics(
      routineId: map['routine_id'] as int,
      date: DateTime.parse(map['date'] as String),
      totalPoint: (map['total_point'] as num).toDouble(),
      totalGainedPoint:
          (map['total_gained_point'] as num).toDouble(),
      totalStone: map['total_stone'] as int,
      totalStoneCompleted:
          map['total_stone_completed'] as int,
      day: map['day'] as String,
    );
  }
}
