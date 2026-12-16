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
  static const int _databaseVersion = 2;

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
      onUpgrade: _onUpgrade,
    );

    return _database!;
  }

  Future<void> _createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE routines (
        routine_id INTEGER PRIMARY KEY AUTOINCREMENT,
        day TEXT NOT NULL UNIQUE
      )
    ''');

    await db.execute('''
      CREATE TABLE stones (
        stone_id INTEGER PRIMARY KEY AUTOINCREMENT,
        work TEXT NOT NULL
      )
    ''');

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

    await db.execute('''
      CREATE TABLE goals (
        goal_id INTEGER PRIMARY KEY AUTOINCREMENT,
        goal TEXT NOT NULL,
        reminder_date TEXT NOT NULL,
        points REAL NOT NULL,
        is_completed INTEGER NOT NULL DEFAULT 0,
        every_year INTEGER NOT NULL DEFAULT 0
      )
    ''');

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

    await _createIndexes(db);
  }

  Future<void> _createIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_routine_stones_stone
      ON routine_stones(stone_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_schedules_stone
      ON stone_schedules(stone_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_routine_schedules
      ON routine_stone_schedules(routine_id, stone_id)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_completions_date
      ON stone_completions(completion_date)
    ''');

    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_analytics_date
      ON analytics(date)
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        ALTER TABLE goals
        ADD COLUMN every_year INTEGER NOT NULL DEFAULT 0
      ''');

      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_routines_day
        ON routines(day)
      ''');
    }
  }

  // ==========================================
  // ROUTINE HELPERS
  // ==========================================

  String getDayName(int dayIndex) {
    const days = [
      'Ordinary',
      'Sunday',
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
    ];

    if (dayIndex < 0 || dayIndex > 7) {
      throw ArgumentError('Invalid day index: $dayIndex');
    }

    return days[dayIndex];
  }

  Future<int> getOrCreateRoutineId(Transaction txn, int dayIndex) async {
    final day = getDayName(dayIndex);

    await txn.insert('routines', {
      'day': day,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);

    final result = await txn.query(
      'routines',
      columns: ['routine_id'],
      where: 'day = ?',
      whereArgs: [day],
      limit: 1,
    );

    return result.first['routine_id'] as int;
  }

  Future<void> syncStoneRoutines(
    Transaction txn,
    int stoneId,
    Iterable<int> dayIndexes,
  ) async {
    final routineIds = <int>{};

    for (final dayIndex in dayIndexes) {
      final routineId = await getOrCreateRoutineId(txn, dayIndex);

      routineIds.add(routineId);

      await txn.insert('routine_stones', {
        'routine_id': routineId,
        'stone_id': stoneId,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    if (routineIds.isEmpty) {
      await txn.delete(
        'routine_stones',
        where: 'stone_id = ?',
        whereArgs: [stoneId],
      );
    } else {
      final placeholders = List.filled(routineIds.length, '?').join(', ');

      await txn.delete(
        'routine_stones',
        where: 'stone_id = ? AND routine_id NOT IN ($placeholders)',
        whereArgs: [stoneId, ...routineIds],
      );
    }
  }

  // ==========================================
  // GOALS
  // ==========================================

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

  // ==========================================
  // ROUTINES
  // ==========================================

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

  Future<int> deleteRoutine(int routineId) async {
    final db = await database;

    return db.delete(
      'routines',
      where: 'routine_id = ?',
      whereArgs: [routineId],
    );
  }

  // ==========================================
  // STONES
  // ==========================================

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

      await syncStoneRoutines(txn, stoneId, stone.day_point_time_period.keys);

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
    final db = await database;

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

      // Reset completion status for this Stone.
      await txn.delete(
        'stone_completions',
        where: 'stone_id = ?',
        whereArgs: [stoneId],
      );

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

      await syncStoneRoutines(txn, stoneId, stone.day_point_time_period.keys);

      return count;
    });
  }

  Future<int> deleteStone(int stoneId) async {
    final db = await database;

    return db.delete('stones', where: 'stone_id = ?', whereArgs: [stoneId]);
  }

  // ==========================================
  // STONE COMPLETIONS
  // ==========================================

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

  // ==========================================
  // ROUTINE-SPECIFIC SCHEDULES
  // ==========================================

  Future<void> updateRoutineStoneSchedules(
    int routineId,
    int stoneId,
    Map<int, PHMP> schedules,
  ) async {
    final db = await database;

    await db.transaction((txn) async {
      final association = await txn.query(
        'routine_stones',
        where: 'routine_id = ? AND stone_id = ?',
        whereArgs: [routineId, stoneId],
        limit: 1,
      );

      if (association.isEmpty) {
        throw StateError(
          'Stone $stoneId is not associated with routine $routineId.',
        );
      }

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

  // ==========================================
  // ANALYTICS
  // ==========================================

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

  // ==========================================
  // DATABASE
  // ==========================================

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
