import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/goal.dart';
import 'package:milestone/storage/database.dart';

class GoalEdit extends StatefulWidget {
  const GoalEdit({super.key, this.goalId});

  final int? goalId;

  @override
  State<GoalEdit> createState() => _GoalEditState();
}

class _GoalEditState extends State<GoalEdit> {
  final TextEditingController goalController = TextEditingController();

  final FixedExtentScrollController pointController =
      FixedExtentScrollController(initialItem: 0);

  final FixedExtentScrollController dayController =
      FixedExtentScrollController();

  final FixedExtentScrollController monthController =
      FixedExtentScrollController();

  final FixedExtentScrollController yearController =
      FixedExtentScrollController();

  static const int firstYear = 2000;
  static const int lastYear = 2100;

  DateTime selectedDate = DateTime.now();//

  int selectedPoints = 0;//
  late DatabaseHelper db;

  bool isLoading = false;

  final List<String> months = [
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

  int get daysInSelectedMonth {
    return DateTime(selectedDate.year, selectedDate.month + 1, 0).day;
  }

  @override
  void initState() {
    db=DatabaseHelper.instance;
    super.initState();

    if (widget.goalId != null) {
      loadGoal(widget.goalId!);
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          syncDatePickers();
        }
      });
    }
  }




  Future<GoalItem?> getGoalById(int goalId) async {
    return await db.getGoalById(goalId);
  }

  Future<void> insertGoal(GoalItem goal) async {
    await db.insertGoal(goal);
  }

  Future<void> updateGoal(int goalId, GoalItem goal,context) async {
    await db.updateGoal(goal);
    Navigator.pop(context);
  }




  Future<void> loadGoal(int goalId) async {
    setState(() {
      isLoading = true;
    });

    final goal = await getGoalById(goalId);

    if (!mounted) return;

    if (goal != null) {
      goalController.text = goal.goal;
      selectedDate = goal.reminderDate;
      selectedPoints = goal.points.round();

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        pointController.jumpToItem(selectedPoints);
        syncDatePickers();
      });
    }

    setState(() {
      isLoading = false;
    });
  }

  void syncDatePickers() {
    dayController.jumpToItem(selectedDate.day - 1);
    monthController.jumpToItem(selectedDate.month - 1);
    yearController.jumpToItem(selectedDate.year - firstYear);
  }

  void updateDate({int? day, int? month, int? year}) {
    final newYear = year ?? selectedDate.year;
    final newMonth = month ?? selectedDate.month;

    final maximumDay = DateTime(newYear, newMonth + 1, 0).day;

    final newDay = (day ?? selectedDate.day).clamp(1, maximumDay);

    setState(() {
      selectedDate = DateTime(
        newYear,
        newMonth,
        newDay,
        selectedDate.hour,
        selectedDate.minute,
      );
    });

    if (day == null && newDay != selectedDate.day) {
      dayController.jumpToItem(newDay - 1);
    }
  }

  Widget buildDatePicker({
    required String title,
    required FixedExtentScrollController controller,
    required int itemCount,
    required int selectedIndex,
    required String Function(int index) itemText,
    required Function(int index) onChanged,
  }) {
    return Expanded(
      child: Column(
        children: [
          SizedBox(
            height: 25,
            child: Center(
              child: Text(
                title,
                style: GoogleFonts.quicksand(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          Expanded(
            child: CupertinoPicker(
              scrollController: controller,
              itemExtent: 70,
              looping: true,
              useMagnifier: false,
              magnification: 1,
              selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(
                background: Color.fromARGB(0, 0, 255, 200),
              ),
              onSelectedItemChanged: onChanged,
              children: List.generate(itemCount, (index) {
                return Center(
                  child: Text(
                    itemText(index),
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                      fontSize: 50,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildDatePickerSection(double pickerHeight) {
    return Container(
      height: pickerHeight,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color.fromARGB(136, 16, 27, 37),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          buildDatePicker(
            title: 'Day',
            controller: dayController,
            itemCount: daysInSelectedMonth,
            selectedIndex: selectedDate.day - 1,
            itemText: (index) => (index + 1).toString(),
            onChanged: (index) {
              updateDate(day: index + 1);
            },
          ),

          const SizedBox(width: 8),

          buildDatePicker(
            title: 'Month',
            controller: monthController,
            itemCount: 12,
            selectedIndex: selectedDate.month - 1,
            itemText: (index) => months[index],
            onChanged: (index) {
              updateDate(month: index + 1);
              dayController.jumpToItem(selectedDate.day - 1);
            },
          ),

          const SizedBox(width: 8),

          buildDatePicker(
            title: 'Year',
            controller: yearController,
            itemCount: lastYear - firstYear + 1,
            selectedIndex: selectedDate.year - firstYear,
            itemText: (index) => (firstYear + index).toString(),
            onChanged: (index) {
              updateDate(year: firstYear + index);
              dayController.jumpToItem(selectedDate.day - 1);
            },
          ),
        ],
      ),
    );
  }



  Widget buildPointPicker(double pickerHeight) {
    return Container(
      height: pickerHeight,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color.fromARGB(136, 16, 27, 37),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // LEFT: POINTS PICKER
          Expanded(
            flex: 1,
            child: Column(
              children: [
                SizedBox(
                  height: 30,
                  child: Center(
                    child: Text(
                      'Points',
                      style: GoogleFonts.quicksand(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 54, 56, 68),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: CupertinoPicker(
                      scrollController: pointController,
                      looping: true,
                      itemExtent: 40,
                      useMagnifier: false,
                      magnification: 1,
                      selectionOverlay:
                          const CupertinoPickerDefaultSelectionOverlay(
                            background: Color.fromARGB(0, 0, 255, 200),
                          ),
                      onSelectedItemChanged: (value) {
                        setState(() {
                          selectedPoints = value;
                        });
                      },
                      children: List.generate(101, (index) {
                        return Center(
                          child: Text(
                            index.toString(),
                            style: GoogleFonts.quicksand(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 15),

          Expanded(
            flex: 2,
            child: Column(
              children: [
                Expanded(
                  flex: 2,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 54, 56, 68),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Current Reminder',
                          style: GoogleFonts.quicksand(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        Text(
                          formattedDate,
                          style: GoogleFonts.quicksand(
                            color: Colors.tealAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),

                        Text(
                          '$selectedPoints points',
                          style: GoogleFonts.quicksand(
                            color: Colors.tealAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 8),


                Expanded(
                  flex: 1,
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saveGoal,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.tealAccent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        widget.goalId == null ? 'Create Goal' : 'Update Goal',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.quicksand(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String get formattedDate {
    return '${selectedDate.day.toString().padLeft(2, '0')}/'
        '${selectedDate.month.toString().padLeft(2, '0')}/'
        '${selectedDate.year}';
  }

  Future<void> saveGoal() async {
    if (goalController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter the goal name')),
      );
      return;
    }

    if (selectedPoints == 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select the points')));
      return;
    }

    final goal = GoalItem(
      goalId: widget.goalId,
      goal: goalController.text.trim(),
      reminderDate: selectedDate,
      points: selectedPoints.toDouble(),
    );

    if (widget.goalId == null) {
      await insertGoal(goal);
    } else {
      await updateGoal(widget.goalId!, goal,context);
    }

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  void dispose() {
    goalController.dispose();
    pointController.dispose();
    dayController.dispose();
    monthController.dispose();
    yearController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        resizeToAvoidBottomInset: false,
      backgroundColor: const Color.fromARGB(255, 39, 52, 54),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.tealAccent),
            )
          : LayoutBuilder(
              builder: (context, constraints) {
                final availableHeight = constraints.maxHeight;

                final pointPickerHeight = (availableHeight * 0.35).clamp(
                  180.0,
                  300.0,
                );

                final datePickerHeight = (availableHeight * 0.4).clamp(
                  130.0,
                  350.0,
                );

                return Column(
                  children: [
                    // MAIN APP BAR
                    Container(
                      height: 120,
                      width: double.infinity,
                      color: Colors.black,
                      padding: const EdgeInsets.only(
                        top: 15,
                        bottom: 20,
                        left: 20,
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          'MILESTONE',
                          style: GoogleFonts.quicksand(
                            color: Colors.white,
                            fontSize: 33,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                    ),

                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 10,
                          left: 20,
                          right: 20,
                          bottom: 30,
                        ),
                        child: Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Container(
                                height: 180,
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10
                                ),
                                decoration: BoxDecoration(
                                  color: const Color.fromARGB(136, 16, 27, 37),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.goalId == null
                                          ? 'New Goal'
                                          : 'Edit Goal',
                                      style: GoogleFonts.quicksand(
                                        color: Colors.white,
                                        fontSize: 25,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    TextField(
                                      controller: goalController,
                                      cursorColor: const Color.fromARGB(
                                        255,
                                        151,
                                        248,
                                        255,
                                      ),
                                      style: GoogleFonts.quicksand(
                                        color: Colors.white,
                                        fontSize: 20,
                                      ),
                                      decoration: InputDecoration(
                                        hintText: 'Enter your goal',
                                        hintStyle: GoogleFonts.quicksand(
                                          color: Colors.white54,
                                        ),
                                        filled: true,
                                        fillColor: const Color.fromARGB(
                                          255,
                                          54,
                                          56,
                                          68,
                                        ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 15,
                                              vertical: 17,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              buildDatePickerSection(datePickerHeight),

                              buildPointPicker(pointPickerHeight),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
    );
  }
}
