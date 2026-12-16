import 'package:flutter/material.dart';
import 'package:milestone/DTOs/routine.dart';
import 'package:milestone/DTOs/stone.dart';
import 'package:milestone/screens/stone_selection.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/storage/database.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  // final List<Routine> routines = [
  //   const Routine(routineId: 1, stones: [], day: 'Sunday'),
  //   const Routine(routineId: 2, stones: [], day: 'Monday'),
  //   const Routine(routineId: 3, stones: [], day: 'Tuesday'),
  // ];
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

  @override
  void initState() {
    db = DatabaseHelper.instance;
    todayIndex = DateTime.now().weekday % 7 + 1;
    super.initState();
  }

  Future<void> loadRoutines() async {
    routines = await db.getAllRoutines();
  }

  Routine get selectedRoutine {
    return routines.firstWhere(
      (routine) => routine.routineId == todayIndex,
      orElse: () => routines.firstWhere(
        (routine) => routine.routineId == dayIndex,
        orElse: () =>
            Routine(routineId: dayIndex, stones: [], day: selectedDay),
      ),
    );
  }


  void onDaySelected(int day) {
    setState(() {
      dayIndex = day;
      selectedDay = dayOptions[day];
    });
  }

  void showDaySelectionDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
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
                        style: GoogleFonts.quicksand(color: Colors.white),
                      ),

                      value: day,
                      groupValue: selectedDay,
                      activeColor: Colors.tealAccent,

                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() {
                            selectedDay = value;
                          });

                          onDaySelected(dayOptions.indexOf(value));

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
      },
    );
  }

  void openStoneSelect(int routineId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => StoneSelect(routineId: routineId),
      ),
    ).then((_) {
      setState(() {});
    });
  }

  Widget buildStoneCard(StoneItem stone) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),

      padding: const EdgeInsets.all(12),

      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.diamond, size: 30, color: Colors.teal),

          const SizedBox(height: 10),

          Text(
            stone.work,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),

          const SizedBox(height: 5),

          Text(
            '${stone.getPoints(todayIndex)} points',
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget buildAddStoneCard(int routineId) {
    return Column(
      children: [
        GestureDetector(
          onTap: () {
            openStoneSelect(routineId);
          },

          child: Container(
            height: 100,
            margin: const EdgeInsets.only(bottom: 15),

            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white70, width: 1.5),
            ),

            child: const Center(
              child: Icon(Icons.add, color: Colors.white, size: 40),
            ),
          ),
        ),
        SizedBox(height: 200),
      ],
    );
  }

  Widget buildRoutineWidget(Routine routine) {
    return Container(
      decoration: const BoxDecoration(color: Color(0xFF2A4342)),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Routine header
          Expanded(
            flex: 1,
            child: Container(
              height: 60,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15),
              color: const Color.fromARGB(255, 54, 56, 68),

              child: Row(
                children: [
                  // Selected day
                  Expanded(
                    child: Text(
                      selectedDay,
                      style: GoogleFonts.quicksand(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  // Day selection button
                  IconButton(
                    onPressed: showDaySelectionDialog,
                    icon: const Icon(
                      Icons.arrow_drop_down_circle_outlined,
                      color: Colors.tealAccent,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 5),

          Expanded(
            flex: 9,
            child: ListView.builder(
              key: PageStorageKey<int>(routine.routineId),

              itemCount: routine.stones.length + 1,
              padding: const EdgeInsets.all(5),

              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),

              itemBuilder: (context, index) {
                if (index == routine.stones.length) {
                  return buildAddStoneCard(routine.routineId);
                }

                return Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: buildStoneCard(routine.stones[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return buildRoutineWidget(selectedRoutine);
  }
}
