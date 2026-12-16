import 'package:milestone/DTOs/analytic.dart';
import 'package:milestone/DTOs/goal.dart';
import 'package:milestone/DTOs/routine.dart';
import 'package:milestone/DTOs/stone.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  DatabaseHelper._();

  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _databaseName = 'milestone_v2.db';
  static const int _databaseVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) {
      return _database!;
    }

    final databasePath = path.join(await getDatabasesPath(), _databaseName);

    _database = await openDatabase(
      databasePath,
      version: _databaseVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createTables,
    );

    return _database!;
  }

  Future<void> _createTables(Database db, int version) async {
    // ROUTINES
    await db.execute('''
    CREATE TABLE routines (
      routine_id INTEGER PRIMARY KEY AUTOINCREMENT,
      day TEXT NOT NULL
    )
  ''');

    // STONES: independent of routines
    await db.execute('''
    CREATE TABLE stones (
      stone_id INTEGER PRIMARY KEY AUTOINCREMENT,
      work TEXT NOT NULL
    )
  ''');

    // MANY-TO-MANY RELATIONSHIP
    await db.execute('''
    CREATE TABLE routine_stones (
      routine_id INTEGER NOT NULL,
      stone_id INTEGER NOT NULL,

      PRIMARY KEY (routine_id, stone_id),

      FOREIGN KEY (routine_id)
        REFERENCES routines(routine_id)
        ON DELETE CASCADE,

      FOREIGN KEY (stone_id)
        REFERENCES stones(stone_id)
        ON DELETE CASCADE
    )
  ''');

    // DEFAULT / ORDINARY STONE SCHEDULES
    // day_index = 0 means the general default schedule.
    // day_index = 1 to 7 means a default for a particular weekday.
    await db.execute('''
    CREATE TABLE stone_schedules (
      schedule_id INTEGER PRIMARY KEY AUTOINCREMENT,
      stone_id INTEGER NOT NULL,
      day_index INTEGER NOT NULL,
      point REAL NOT NULL,
      hour INTEGER NOT NULL,
      minute INTEGER NOT NULL,
      period TEXT NOT NULL,

      UNIQUE(stone_id, day_index),

      FOREIGN KEY (stone_id)
        REFERENCES stones(stone_id)
        ON DELETE CASCADE
    )
  ''');

    // ROUTINE-SPECIFIC SCHEDULE OVERRIDES
    await db.execute('''
    CREATE TABLE routine_stone_schedules (
      schedule_id INTEGER PRIMARY KEY AUTOINCREMENT,
      routine_id INTEGER NOT NULL,
      stone_id INTEGER NOT NULL,
      day_index INTEGER NOT NULL,
      point REAL NOT NULL,
      hour INTEGER NOT NULL,
      minute INTEGER NOT NULL,
      period TEXT NOT NULL,

      UNIQUE(routine_id, stone_id, day_index),

      FOREIGN KEY (routine_id, stone_id)
        REFERENCES routine_stones(routine_id, stone_id)
        ON DELETE CASCADE
    )
  ''');

    // STONE COMPLETIONS: tracked separately for each routine
    await db.execute('''
    CREATE TABLE stone_completions (
      routine_id INTEGER NOT NULL,
      stone_id INTEGER NOT NULL,
      completion_date TEXT NOT NULL,

      PRIMARY KEY (routine_id, stone_id, completion_date),

      FOREIGN KEY (routine_id, stone_id)
        REFERENCES routine_stones(routine_id, stone_id)
        ON DELETE CASCADE
    )
  ''');

    // GOALS
    await db.execute('''
    CREATE TABLE goals (
      goal_id INTEGER PRIMARY KEY AUTOINCREMENT,
      goal TEXT NOT NULL,
      reminder_date TEXT NOT NULL,
      points REAL NOT NULL,
      is_completed INTEGER NOT NULL DEFAULT 0
    )
  ''');

    // ANALYTICS
    await db.execute('''
    CREATE TABLE analytics (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      routine_id INTEGER NOT NULL,
      date TEXT NOT NULL,
      total_point REAL NOT NULL,
      total_gained_point REAL NOT NULL,
      total_stone INTEGER NOT NULL,
      total_stone_completed INTEGER NOT NULL,
      day TEXT NOT NULL,

      UNIQUE(routine_id, date),

      FOREIGN KEY (routine_id)
        REFERENCES routines(routine_id)
        ON DELETE CASCADE
    )
  ''');

    // INDEXES
    await db.execute('''
    CREATE INDEX idx_routine_stones_stone
    ON routine_stones(stone_id)
  ''');

    await db.execute('''
    CREATE INDEX idx_schedules_stone
    ON stone_schedules(stone_id)
  ''');

    await db.execute('''
    CREATE INDEX idx_routine_schedules
    ON routine_stone_schedules(routine_id, stone_id)
  ''');

    await db.execute('''
    CREATE INDEX idx_completions_date
    ON stone_completions(completion_date)
  ''');

    await db.execute('''
    CREATE INDEX idx_analytics_date
    ON analytics(date)
  ''');
  }

  Future<int> insertGoal(GoalItem goal) async {
    final db = await database;

    return db.insert('goals', goal.toMap());
  }

  Future<GoalItem?> getGoalById(int goalId) async {
    final db = await database;

    final result = await db.query(
      'goals',
      where: 'goal_id = ?',
      whereArgs: [goalId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return GoalItem.fromMap(result.first);
  }

  Future<List<GoalItem>> getAllGoals() async {
    final db = await database;

    final result = await db.query('goals', orderBy: 'reminder_date ASC');

    return result.map(GoalItem.fromMap).toList();
  }

  Future<int> updateGoal(GoalItem goal) async {
    final db = await database;

    return db.update(
      'goals',
      goal.toMap(),
      where: 'goal_id = ?',
      whereArgs: [goal.goalId],
    );
  }

  Future<int> deleteGoal({required int goalId}) async {
    final db = await database;

    return db.delete('goals', where: 'goal_id = ?', whereArgs: [goalId]);
  }

  Future<int> insertRoutine({
    required String day,
    List<StoneItem> stones = const [],
  }) async {
    final db = await database;

    return db.transaction((txn) async {
      final routineId = await txn.insert('routines', {'day': day});

      for (final stone in stones) {
        final stoneId = await txn.insert('stones', {
          'routine_id': routineId,
          'work': stone.work,
        });

        for (final entry in stone.day_point_time_period.entries) {
          await txn.insert(
            'stone_schedules',
            entry.value.toMap(stoneId, entry.key),
          );
        }
      }

      return routineId;
    });
  }

  Future<Routine?> getRoutineById(
    int routineId, {
    DateTime? completionDate,
  }) async {
    final db = await database;

    final result = await db.query(
      'routines',
      where: 'routine_id = ?',
      whereArgs: [routineId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    final stones = await getStonesByRoutineId(
      routineId,
      completionDate: completionDate,
    );

    return Routine(
      routineId: routineId,
      day: result.first['day'] as String,
      stones: stones,
    );
  }

  Future<List<Routine>> getAllRoutines({DateTime? completionDate}) async {
    final db = await database;

    final result = await db.query('routines', orderBy: 'routine_id ASC');

    final routines = <Routine>[];

    for (final row in result) {
      final id = row['routine_id'] as int;

      final stones = await getStonesByRoutineId(
        id,
        completionDate: completionDate,
      );

      routines.add(
        Routine(routineId: id, day: row['day'] as String, stones: stones),
      );
    }

    return routines;
  }

  Future<int> updateRoutine({
    required int routineId,
    required String day,
    required List<StoneItem> stones,
  }) async {
    final db = await database;

    return db.transaction((txn) async {
      final count = await txn.update(
        'routines',
        {'day': day},
        where: 'routine_id = ?',
        whereArgs: [routineId],
      );

      if (count == 0) return 0;

      final retainedIds = <int>[];

      for (final stone in stones) {
        int stoneId;

        if (stone.stoneId == 0) {
          stoneId = await txn.insert('stones', {
            'routine_id': routineId,
            'work': stone.work,
          });
        } else {
          final updated = await txn.update(
            'stones',
            {'work': stone.work},
            where: 'stone_id = ? AND routine_id = ?',
            whereArgs: [stone.stoneId, routineId],
          );

          if (updated == 0) {
            throw StateError(
              'Stone ${stone.stoneId} does not belong to this routine.',
            );
          }

          stoneId = stone.stoneId!;

          await txn.delete(
            'stone_schedules',
            where: 'stone_id = ?',
            whereArgs: [stoneId],
          );
        }

        retainedIds.add(stoneId);

        for (final entry in stone.day_point_time_period.entries) {
          await txn.insert(
            'stone_schedules',
            entry.value.toMap(stoneId, entry.key),
          );
        }
      }

      if (retainedIds.isEmpty) {
        await txn.delete(
          'stones',
          where: 'routine_id = ?',
          whereArgs: [routineId],
        );
      } else {
        final placeholders = List.filled(retainedIds.length, '?').join(', ');

        await txn.delete(
          'stones',
          where: 'routine_id = ? AND stone_id NOT IN ($placeholders)',
          whereArgs: [routineId, ...retainedIds],
        );
      }

      return 1;
    });
  }

  Future<int> deleteRoutine(int routineId) async {
    final db = await database;

    return db.delete(
      'routines',
      where: 'routine_id = ?',
      whereArgs: [routineId],
    );
  }

  Future<int> insertStone(StoneItem stone) async {
    final db = await database;

    return db.transaction((txn) async {
      final stoneId = await txn.insert('stones', {'work': stone.work});

      for (final entry in stone.day_point_time_period.entries) {
        await txn.insert(
          'stone_schedules',
          entry.value.toMap(stoneId, entry.key),
        );
      }

      return stoneId;
    });
  }

  Future<StoneItem?> getStoneById(
    int stoneId, {
    int? routineId,
    DateTime? completionDate,
  }) async {
    final db = await database;

    final result = await db.query(
      'stones',
      where: 'stone_id = ?',
      whereArgs: [stoneId],
      limit: 1,
    );

    if (result.isEmpty) return null;

    final schedules = await db.query(
      'stone_schedules',
      where: 'stone_id = ?',
      whereArgs: [stoneId],
    );

    final scheduleMap = <int, PHMP>{};

    for (final row in schedules) {
      scheduleMap[row['day_index'] as int] = PHMP.fromMap(row);
    }

    if (routineId != null) {
      final overrides = await db.query(
        'routine_stone_schedules',
        where: 'routine_id = ? AND stone_id = ?',
        whereArgs: [routineId, stoneId],
      );

      for (final row in overrides) {
        scheduleMap[row['day_index'] as int] = PHMP.fromMap(row);
      }
    }

    bool completed = false;

    if (routineId != null) {
      completed = await isStoneCompleted(
        routineId: routineId,
        stoneId: stoneId,
        date: completionDate ?? DateTime.now(),
      );
    }

    return StoneItem(
      stoneId: stoneId,
      work: result.first['work'] as String,
      day_point_time_period: scheduleMap,
      isCompleted: completed,
    );
  }

  Future<List<StoneItem>> getAllStones() async {
    final db = await DatabaseHelper.instance.database;

    final result = await db.query('stones', orderBy: 'stone_id ASC');

    final stones = <StoneItem>[];

    for (final row in result) {
      final stoneId = row['stone_id'] as int;

      final schedules = await db.query(
        'stone_schedules',
        where: 'stone_id = ?',
        whereArgs: [stoneId],
      );

      final scheduleMap = <int, PHMP>{};

      for (final schedule in schedules) {
        scheduleMap[schedule['day_index'] as int] = PHMP.fromMap(schedule);
      }

      stones.add(
        StoneItem(
          stoneId: stoneId,
          work: row['work'] as String,
          day_point_time_period: scheduleMap,
        ),
      );
    }

    return stones;
  }

  Future<List<StoneItem>> getStonesByRoutineId(
    int routineId, {
    DateTime? completionDate,
  }) async {
    final db = await database;

    final result = await db.query(
      'routine_stones',
      columns: ['stone_id'],
      where: 'routine_id = ?',
      whereArgs: [routineId],
      orderBy: 'stone_id ASC',
    );

    final stones = <StoneItem>[];

    for (final row in result) {
      final id = row['stone_id'] as int;

      final stone = await getStoneById(
        id,
        routineId: routineId,
        completionDate: completionDate,
      );

      if (stone != null) {
        stones.add(stone);
      }
    }

    return stones;
  }

  Future<int> updateStone(int stoneId, StoneItem stone) async {
    final db = await database;

    return db.transaction((txn) async {
      final count = await txn.update(
        'stones',
        {'work': stone.work},
        where: 'stone_id = ?',
        whereArgs: [stoneId],
      );

      if (count == 0) return 0;

      await txn.delete(
        'stone_schedules',
        where: 'stone_id = ?',
        whereArgs: [stoneId],
      );

      for (final entry in stone.day_point_time_period.entries) {
        await txn.insert(
          'stone_schedules',
          entry.value.toMap(stoneId, entry.key),
        );
      }

      return count;
    });
  }

  Future<int> deleteStone(int stoneId) async {
    final db = await database;

    return db.delete('stones', where: 'stone_id = ?', whereArgs: [stoneId]);
  }

  Future<int> updateStoneCompletion({
    required int routineId,
    required int stoneId,
    required DateTime date,
    required bool isCompleted,
  }) async {
    final db = await database;
    final dateString = dateOnly(date);

    if (isCompleted) {
      return db.insert('stone_completions', {
        'routine_id': routineId,
        'stone_id': stoneId,
        'completion_date': dateString,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    return db.delete(
      'stone_completions',
      where: '''
      routine_id = ?
      AND stone_id = ?
      AND completion_date = ?
    ''',
      whereArgs: [routineId, stoneId, dateString],
    );
  }

  Future<bool> isStoneCompleted({
    required int routineId,
    required int stoneId,
    required DateTime date,
  }) async {
    final db = await database;

    final result = await db.query(
      'stone_completions',
      columns: ['stone_id'],
      where: '''
      routine_id = ?
      AND stone_id = ?
      AND completion_date = ?
    ''',
      whereArgs: [routineId, stoneId, dateOnly(date)],
      limit: 1,
    );

    return result.isNotEmpty;
  }

  Future<List<int>> getCompletedStoneIdsByDate(
    DateTime date, {
    int? routineId,
  }) async {
    final db = await database;

    final result = await db.query(
      'stone_completions',
      columns: ['stone_id'],
      where:
          '''
      completion_date = ?
      ${routineId != null ? 'AND routine_id = ?' : ''}
    ''',
      whereArgs: [dateOnly(date), if (routineId != null) routineId],
      distinct: true,
    );

    return result.map((row) => row['stone_id'] as int).toList();
  }

  Future<void> updateRoutineStoneSchedules(
    int routineId,
    int stoneId,
    Map<int, PHMP> schedules,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      await txn.delete(
        'routine_stone_schedules',
        where: 'routine_id = ? AND stone_id = ?',
        whereArgs: [routineId, stoneId],
      );

      for (final entry in schedules.entries) {
        await txn.insert('routine_stone_schedules', {
          ...entry.value.toMap(stoneId, entry.key),
          'routine_id': routineId,
        });
      }
    });
  }

  Future<int> saveAnalytics(Analytics analytics) async {
    final db = await database;

    return db.insert(
      'analytics',
      analytics.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Analytics?> getAnalyticsByRoutineAndDate({
    required int routineId,
    required DateTime date,
  }) async {
    final db = await database;

    final result = await db.query(
      'analytics',
      where: 'routine_id = ? AND date = ?',
      whereArgs: [routineId, dateOnly(date)],
      limit: 1,
    );

    if (result.isEmpty) return null;

    return Analytics.fromMap(result.first);
  }

  Future<List<Analytics>> getAnalyticsByDate(DateTime date) async {
    final db = await database;

    final result = await db.query(
      'analytics',
      where: 'date = ?',
      whereArgs: [dateOnly(date)],
      orderBy: 'routine_id ASC',
    );

    return result.map(Analytics.fromMap).toList();
  }

  Future<List<Analytics>> getAnalyticsByRoutine(int routineId) async {
    final db = await database;

    final result = await db.query(
      'analytics',
      where: 'routine_id = ?',
      whereArgs: [routineId],
      orderBy: 'date DESC',
    );

    return result.map(Analytics.fromMap).toList();
  }

  Future<int> deleteAnalyticsByDate(DateTime date) async {
    final db = await database;

    return db.delete(
      'analytics',
      where: 'date = ?',
      whereArgs: [dateOnly(date)],
    );
  }

  Future<int> deleteAnalyticsOlderThan30Days() async {
    final db = await database;

    final cutoff = dateOnly(DateTime.now().subtract(const Duration(days: 30)));

    return db.delete('analytics', where: 'date < ?', whereArgs: [cutoff]);
  }

  Future<void> cleanOldAnalytics() async {
    await deleteAnalyticsOlderThan30Days();
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
      _database = null;
    }
  }
}

String dateOnly(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');

  return '$year-$month-$day';
}
