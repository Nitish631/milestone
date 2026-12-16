import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/stone.dart';
import 'package:milestone/storage/database.dart';

class EditStone extends StatefulWidget {
  const EditStone({super.key, this.stoneId});

  final int? stoneId;

  @override
  State<EditStone> createState() => _EditStoneState();
}

class _EditStoneState extends State<EditStone> {
  final TextEditingController workController = TextEditingController();

  final FixedExtentScrollController hourController =
      FixedExtentScrollController(initialItem: 5);

  final FixedExtentScrollController minuteController =
      FixedExtentScrollController(initialItem: 0);

  final FixedExtentScrollController periodController =
      FixedExtentScrollController(initialItem: 0);

  final FixedExtentScrollController pointController =
      FixedExtentScrollController(initialItem: 0);
  late DatabaseHelper db;
  final Map<int, PHMP> dayPointTimePeriod = {};

  final List<String> days = [
    'Ordinary',
    'Sunday',
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
  ];

  int selectedDayIndex = 0;

  int selectedHour = 6;
  int selectedMinute = 0;
  String selectedPeriod = 'AM';
  int selectedPoints = 0;

  bool isCurrentDayConfigured = false;
  bool isLoading = false;

  @override
  void initState() {
    db = DatabaseHelper.instance;
    selectedDayIndex = DateTime.now().weekday % 7 + 1;
    super.initState();

    if (widget.stoneId != null) {
      loadStone(widget.stoneId!);
    }
  }

  void showCustomSnackBar(String message, {bool isError = true}) {
    final messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.only(left: 20, right: 20, bottom: 20),
        duration: const Duration(seconds: 3),
        content: Material(
          elevation: 50,
          shadowColor: Colors.black.withValues(alpha: 0.5),
          color: const Color.fromRGBO(20, 29, 35, 0.8),
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 70,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isError
                    ? Colors.redAccent.withValues(alpha: 0.5)
                    : Colors.tealAccent.withValues(alpha: 0.5),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isError ? Icons.error_outline : Icons.check_circle_outline,
                  color: isError ? Colors.redAccent : Colors.tealAccent,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<StoneItem?> getStoneById(int stoneId) async {
    return await db.getStoneById(stoneId);
  }

  Future<void> insertStone(StoneItem stone) async {
    await db.insertStone(stone);
  }

  Future<void> updateStone(int stoneId, StoneItem stone) async {
    await db.updateStone(stoneId, stone);
  }

  Future<void> loadStone(int stoneId) async {
    setState(() {
      isLoading = true;
    });

    final stone = await getStoneById(stoneId);

    if (!mounted) return;

    if (stone != null) {
      workController.text = stone.work;
      dayPointTimePeriod.addAll(stone.day_point_time_period);

      _loadDayValues(selectedDayIndex);
    }

    setState(() {
      isLoading = false;
    });
  }

  void _saveCurrentDayToMap() {
    if (selectedPoints == 0) {
      dayPointTimePeriod.remove(selectedDayIndex);
      return;
    }

    dayPointTimePeriod[selectedDayIndex] = PHMP(
      point: selectedPoints.toDouble(),
      hour: selectedHour,
      minute: selectedMinute,
      period: selectedPeriod,
    );
  }

  void _loadDayValues(int dayIndex) {
    final data = dayPointTimePeriod[dayIndex];

    if (data == null) {
      selectedHour = 6;
      selectedMinute = 0;
      selectedPeriod = 'AM';
      selectedPoints = 0;
      isCurrentDayConfigured = false;
    } else {
      selectedHour = data.hour;
      selectedMinute = data.minute;
      selectedPeriod = data.period;
      selectedPoints = data.point.round();
      isCurrentDayConfigured = true;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      hourController.jumpToItem(selectedHour - 1);
      minuteController.jumpToItem(selectedMinute);
      periodController.jumpToItem(selectedPeriod == 'AM' ? 0 : 1);
      pointController.jumpToItem(selectedPoints);
    });
  }

  void resetCurrentDay() {
    setState(() {
      selectedHour = 6;
      selectedMinute = 0;
      selectedPeriod = 'AM';
      selectedPoints = 0;

      isCurrentDayConfigured = false;

      dayPointTimePeriod.remove(selectedDayIndex);

      hourController.jumpToItem(5);
      minuteController.jumpToItem(0);
      periodController.jumpToItem(0);
      pointController.jumpToItem(0);
    });
  }

  Future<void> showDaySelector() async {
    final int? selectedDay = await showDialog<int>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color.fromARGB(255, 26, 33, 31),
          title: Text(
            'Select Day',
            style: GoogleFonts.quicksand(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: days.length,
              itemBuilder: (context, index) {
                return RadioListTile<int>(
                  value: index,
                  groupValue: selectedDayIndex,
                  activeColor: Colors.tealAccent,
                  title: Text(
                    days[index],
                    style: GoogleFonts.quicksand(color: Colors.white),
                  ),
                  onChanged: (value) {
                    Navigator.pop(context, value);
                  },
                );
              },
            ),
          ),
        );
      },
    );

    if (selectedDay == null) return;

    setState(() {
      _saveCurrentDayToMap();

      selectedDayIndex = selectedDay;

      _loadDayValues(selectedDayIndex);
    });
  }

  Widget buildTimePicker({
    required String title,
    required FixedExtentScrollController controller,
    required int itemCount,
    required int selectedValue,
    required Function(int) onChanged,
    required String Function(int) itemText,
  }) {
    return Expanded(
      child: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 54, 56, 68),
                borderRadius: BorderRadius.circular(12),
              ),
              child: CupertinoPicker(
                scrollController: controller,
                looping: title != 'Period',
                itemExtent: 70,
                useMagnifier: false,
                magnification: 1,
                selectionOverlay: const CupertinoPickerDefaultSelectionOverlay(
                  background: Color.fromARGB(0, 78, 252, 255),
                ),
                onSelectedItemChanged: onChanged,
                children: List.generate(itemCount, (index) {
                  return Center(
                    child: Text(
                      itemText(index),
                      style: GoogleFonts.quicksand(
                        color: Colors.white,
                        fontSize: 60,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.quicksand(
              color: Colors.white70,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPointPicker(double pickerHeight) {
    return Container(
      height: pickerHeight,
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Color.fromARGB(136, 16, 27, 37),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 1,
            child: Column(
              children: [
                Container(
                  height: 30,
                  alignment: Alignment.center,
                  child: Text(
                    'Points',
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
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
                          isCurrentDayConfigured = value != 0;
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
                          'Current Schedule',
                          style: GoogleFonts.quicksand(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          days[selectedDayIndex],
                          style: GoogleFonts.quicksand(
                            color: Colors.tealAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '$selectedHour:${selectedMinute.toString().padLeft(2, '0')} $selectedPeriod',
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
                    child: OutlinedButton(
                      onPressed: resetCurrentDay,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(
                          color: Colors.redAccent,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Reset',
                        style: GoogleFonts.quicksand(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Expanded(
                  flex: 1,
                  child: SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: saveStone,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.tealAccent,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        widget.stoneId == null
                            ? 'Create Stone'
                            : 'Update Stone',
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

  Future<void> saveStone() async {
    if (workController.text.trim().isEmpty) {
      showCustomSnackBar('Please enter the work name');
      return;
    }

    _saveCurrentDayToMap();
    if (selectedPoints == 0) {
      showCustomSnackBar('Please select the points');
      return;
    }
    if (dayPointTimePeriod.isEmpty) {
      showCustomSnackBar('Please configure at least one day');
      return;
    }

    final stone = StoneItem(
      stoneId: widget.stoneId,
      work: workController.text.trim(),
      day_point_time_period: Map<int, PHMP>.from(dayPointTimePeriod),
      isCompleted: false,
    );

    if (widget.stoneId == null) {
      await insertStone(stone);
    } else {
      await updateStone(widget.stoneId!, stone);
    }

    if (!mounted) return;

    Navigator.pop(context);
  }

  @override
  void dispose() {
    workController.dispose();
    hourController.dispose();
    minuteController.dispose();
    periodController.dispose();
    pointController.dispose();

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

                final timePickerHeight = (availableHeight * 0.40).clamp(
                  200.0,
                  360.0,
                );

                final pointPickerHeight = (availableHeight * 0.35).clamp(
                  180.0,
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

                    // EDIT STONE SECTION
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          top: 10,
                          left: 20,
                          right: 20,
                          bottom: 20,
                        ),
                        child: Column(
                          children: [
                            Container(
                              height: 150,
                              padding: EdgeInsets.symmetric(horizontal: 10),
                              margin: EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(136, 16, 27, 37),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        widget.stoneId == null
                                            ? 'New Stone'
                                            : 'Edit Stone',
                                        style: GoogleFonts.quicksand(
                                          color: Colors.white,
                                          fontSize: 25,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),

                                      Container(
                                        decoration: BoxDecoration(
                                          color: const Color.fromARGB(
                                            95,
                                            254,
                                            186,
                                            90,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: TextButton.icon(
                                          onPressed: showDaySelector,
                                          icon: const Icon(
                                            Icons.calendar_month,
                                            color: Colors.white,
                                          ),
                                          label: Text(
                                            days[selectedDayIndex],
                                            style: GoogleFonts.quicksand(
                                              color: const Color.fromARGB(
                                                255,
                                                100,
                                                227,
                                                255,
                                              ),
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextField(
                                    controller: workController,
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
                                      hintText: 'Enter your work',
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
                                        borderRadius: BorderRadius.circular(12),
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

                            Expanded(
                              child: Column(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    height: timePickerHeight,
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: const Color.fromARGB(
                                        136,
                                        16,
                                        27,
                                        37,
                                      ),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        buildTimePicker(
                                          title: 'Hour',
                                          controller: hourController,
                                          itemCount: 12,
                                          selectedValue: selectedHour,
                                          itemText: (index) =>
                                              (index + 1).toString(),
                                          onChanged: (value) {
                                            setState(() {
                                              selectedHour = value + 1;
                                              isCurrentDayConfigured = true;
                                            });
                                          },
                                        ),

                                        const SizedBox(width: 8),

                                        buildTimePicker(
                                          title: 'Minute',
                                          controller: minuteController,
                                          itemCount: 60,
                                          selectedValue: selectedMinute,
                                          itemText: (index) =>
                                              index.toString().padLeft(2, '0'),
                                          onChanged: (value) {
                                            setState(() {
                                              selectedMinute = value;
                                              isCurrentDayConfigured = true;
                                            });
                                          },
                                        ),

                                        const SizedBox(width: 8),

                                        buildTimePicker(
                                          title: 'Period',
                                          controller: periodController,
                                          itemCount: 2,
                                          selectedValue: selectedPeriod == 'AM'
                                              ? 0
                                              : 1,
                                          itemText: (index) =>
                                              index == 0 ? 'AM' : 'PM',
                                          onChanged: (value) {
                                            setState(() {
                                              selectedPeriod = value == 0
                                                  ? 'AM'
                                                  : 'PM';
                                              isCurrentDayConfigured = true;
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                  ),

                                  // POINT PICKER
                                  buildPointPicker(pointPickerHeight),
                                ],
                              ),
                            ),

                            const SizedBox(height: 15),
                          ],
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
