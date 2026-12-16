
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/routine.dart';
import 'package:milestone/DTOs/stone.dart';
import 'package:milestone/storage/database.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => HomeState();
}

class HomeState extends State<Home> {
  String selectedSort = 'Time';

  List<Routine> routines = [];

  late DatabaseHelper db;

  final List<String> dayOptions = [
    'Ordinary',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  String selectedDay = 'Ordinary';

  int dayIndex = 0;
  late int todayIndex;

  bool isLoading = true;

  // Stores the routine ID responsible for each displayed Stone.
  final Map<int, int> stoneRoutineIds = {};

  @override
  void initState() {
    super.initState();

    db = DatabaseHelper.instance;

    todayIndex = DateTime.now().weekday % 7 + 1;

    dayIndex = todayIndex;
    selectedDay = dayOptions[todayIndex];

    loadRoutines();
  }

  Future<void> refreshHome() async {
    setState(() {
      isLoading = true;
    });

    await loadRoutines();
  }

  Future<void> loadRoutines() async {
    final loadedRoutines = await db.getAllRoutines();

    if (!mounted) return;

    setState(() {
      routines = loadedRoutines;
      isLoading = false;
    });
  }

  Routine? get ordinaryRoutine {
    for (final routine in routines) {
      if (routine.day == 'Ordinary') {
        return routine;
      }
    }

    return null;
  }

  Routine? get selectedDayRoutine {
    if (selectedDay == 'Ordinary') return null;

    for (final routine in routines) {
      if (routine.day == selectedDay) {
        return routine;
      }
    }

    return null;
  }

  int get effectiveDayIndex {
    if (selectedDay == 'Ordinary') {
      return 0;
    }

    return dayOptions.indexOf(selectedDay);
  }

  // Returns the correct schedule:
  // Selected weekday configuration first, Ordinary otherwise.
  PHMP? getScheduleData(StoneItem stone) {
    if (selectedDay == 'Ordinary') {
      return stone.day_point_time_period[0];
    }

    return stone.day_point_time_period[effectiveDayIndex] ??
        stone.day_point_time_period[0];
  }

  String getScheduleDayName(StoneItem stone) {
    if (selectedDay != 'Ordinary' &&
        stone.day_point_time_period.containsKey(effectiveDayIndex)) {
      return selectedDay;
    }

    if (stone.day_point_time_period.containsKey(0)) {
      return 'Ordinary';
    }

    return '';
  }

  // Combines Ordinary Stones and selected weekday Stones.
  // Duplicate Stones are displayed only once.
  List<StoneItem> get combinedStones {
    final Map<int, StoneItem> combined = {};

    stoneRoutineIds.clear();

    final ordinary = ordinaryRoutine;
    final weekday = selectedDayRoutine;

    // First add all Ordinary Stones.
    if (ordinary != null) {
      for (final stone in ordinary.stones) {
        if (stone.stoneId == null) continue;

        combined[stone.stoneId!] = stone;
        stoneRoutineIds[stone.stoneId!] = ordinary.routineId;
      }
    }

    // Then add or override with selected weekday Stones.
    if (weekday != null) {
      for (final stone in weekday.stones) {
        if (stone.stoneId == null) continue;

        final id = stone.stoneId!;
        final weekdayHasCustomSchedule =
            stone.day_point_time_period.containsKey(effectiveDayIndex);

        if (!combined.containsKey(id)) {
          // This Stone exists only in the weekday routine.
          combined[id] = stone;
          stoneRoutineIds[id] = weekday.routineId;
        } else if (weekdayHasCustomSchedule) {
          // Use the weekday configuration when it is customized.
          combined[id] = stone;
          stoneRoutineIds[id] = weekday.routineId;
        }
        // Otherwise, keep the Ordinary Stone and its routine ID.
      }
    }

    return combined.values.toList();
  }

  // Calculates the date on which the selected weekday occurs.
  DateTime getSelectedScheduleDate(DateTime now) {
    if (selectedDay == 'Ordinary') {
      return DateTime(now.year, now.month, now.day);
    }

    final difference = (effectiveDayIndex - todayIndex + 7) % 7;

    return DateTime(
      now.year,
      now.month,
      now.day + difference,
    );
  }

  String getTimeRemaining(StoneItem stone, DateTime now) {
    final data = getScheduleData(stone);

    if (data == null) return '';

    final timeInMinutes = stone.getTimeInMinutes(data);

    final scheduleDate = getSelectedScheduleDate(now);

    final scheduledTime = DateTime(
      scheduleDate.year,
      scheduleDate.month,
      scheduleDate.day,
      timeInMinutes ~/ 60,
      timeInMinutes % 60,
    );

    final difference = scheduledTime.difference(now);

    if (difference.isNegative) {
      return 'Expired';
    }

    final hours = difference.inHours;
    final minutes = difference.inMinutes % 60;

    if (hours > 0 && minutes > 0) {
      return '${hours}hr ${minutes}min left';
    }

    if (hours > 0) {
      return '${hours}hr left';
    }

    if (minutes > 0) {
      return '${minutes}min left';
    }

    return 'Starting now';
  }

  Future<void> updateCompletion(
    StoneItem stone,
    bool? value,
  ) async {
    if (value == null || stone.isCompleted) return;

    if (stone.stoneId == null) return;

    final routineId = stoneRoutineIds[stone.stoneId!];

    if (routineId == null || routineId == -1) return;

    final now = DateTime.now();

    final remainingTime = getTimeRemaining(stone, now);

    if (remainingTime == 'Expired') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This Stone has expired.'),
        ),
      );
      return;
    }

    try {
      await db.updateStoneCompletion(
        routineId: routineId,
        stoneId: stone.stoneId!,
        date: DateTime(now.year, now.month, now.day),
        isCompleted: value,
      );

      if (!mounted) return;

      setState(() {
        stone.isCompleted = value;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update completion: $e'),
        ),
      );
    }
  }

  List<StoneItem> get sortedStones {
    final result = combinedStones;

    switch (selectedSort) {
      case 'Time':
        result.sort((a, b) {
          final aData = getScheduleData(a);
          final bData = getScheduleData(b);

          if (aData == null && bData == null) return 0;
          if (aData == null) return 1;
          if (bData == null) return -1;

          return a.getTimeInMinutes(aData).compareTo(
                b.getTimeInMinutes(bData),
              );
        });
        break;

      case 'Stone':
        result.sort(
          (a, b) => a.work.toLowerCase().compareTo(
                b.work.toLowerCase(),
              ),
        );
        break;

      case 'Points':
        result.sort((a, b) {
          final aPoints = getScheduleData(a)?.point ?? 0.0;
          final bPoints = getScheduleData(b)?.point ?? 0.0;

          return bPoints.compareTo(aPoints);
        });
        break;
    }

    return result;
  }

  Widget buildStoneCard(StoneItem stone) {
    final now = DateTime.now();

    final remainingTime = getTimeRemaining(stone, now);
    final scheduleDay = getScheduleDayName(stone);
    final points = getScheduleData(stone)?.point ?? 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 54, 56, 68),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stone.work,
                  style: GoogleFonts.quicksand(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  scheduleDay,
                  style: GoogleFonts.quicksand(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${points.toStringAsFixed(0)} pts',
                style: GoogleFonts.quicksand(
                  color: const Color.fromARGB(255, 79, 173, 255),
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                remainingTime,
                style: GoogleFonts.quicksand(
                  color: remainingTime == 'Expired'
                      ? Colors.redAccent
                      : Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

          const SizedBox(width: 10),

          Checkbox(
            value: stone.isCompleted,
            activeColor: Colors.tealAccent,
            checkColor: Colors.black,
            side: const BorderSide(
              color: Colors.white70,
              width: 1.5,
            ),
            onChanged: stone.isCompleted
                ? (value){}
                : (value) {
                  stone.isCompleted=true;
                    updateCompletion(stone, value);
                  },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    final displayStones = sortedStones;

    return Container(
      width: double.infinity,
      color: const Color.fromARGB(255, 17, 28, 27),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Daily Stones',
            style: GoogleFonts.quicksand(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 7,
                  children: ['Time', 'Work', 'Points'].map((sort) {
                    final isSelected = selectedSort == sort;

                    return ChoiceChip(
                      label: Text(
                        sort,
                        style: GoogleFonts.quicksand(
                          color: isSelected
                              ? Colors.black
                              : Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      selected: isSelected,
                      selectedColor: Colors.tealAccent,
                      backgroundColor: const Color.fromARGB(
                        255,
                        54,
                        56,
                        68,
                      ),
                      onSelected: (_) {
                        setState(() {
                          selectedSort = sort;
                        });
                      },
                    );
                  }).toList(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: Text(
                  selectedDay,
                  style: GoogleFonts.quicksand(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),

              IconButton(
                onPressed: showDaySelectionDialog,
                icon: const Icon(
                  Icons.calendar_month,
                  color: Colors.tealAccent,
                  size: 26,
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          Expanded(
            child: ListView.builder(
              itemCount: displayStones.length,
              itemBuilder: (context, index) {
                return buildStoneCard(displayStones[index]);
              },
            ),
          ),
        ],
      ),
    );
  }

  void showDaySelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color.fromARGB(255, 54, 56, 68),
          title: Text(
            'Select Day',
            style: GoogleFonts.quicksand(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: dayOptions.map((day) {
                return RadioListTile<String>(
                  title: Text(
                    day,
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                    ),
                  ),
                  value: day,
                  groupValue: selectedDay,
                  activeColor: Colors.tealAccent,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedDay = value;
                        dayIndex = dayOptions.indexOf(value);
                      });

                      Navigator.pop(context);
                    }
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }
}
