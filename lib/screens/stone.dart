import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/stone.dart';
import 'package:milestone/screens/edit_stone.dart';
import 'package:milestone/storage/database.dart';
import 'dart:ui';

class StonePage extends StatefulWidget {
  const StonePage({super.key});

  @override
  State<StonePage> createState() => _StonePageState();
}

class _StonePageState extends State<StonePage> {
  String selectedSort = 'Time';
  bool isDeletePopuped = false;
  int? deletigStoneId;
  int get todayDayIndex {
    return DateTime.now().weekday % 7 + 1;
  }

  late DatabaseHelper db;
  List<StoneItem> stones = [];

  // final List<StoneItem> stones = [
  //   StoneItem(
  //     stoneId: 1,
  //     work: 'Morning Exercise',
  //     day_point_time_period: {
  //       0: const PHMP(point: 50, hour: 6, minute: 0, period: 'AM'),
  //       1: const PHMP(point: 10, hour: 6, minute: 30, period: 'AM'),
  //       2: const PHMP(point: 15, hour: 7, minute: 0, period: 'AM'),
  //       3: const PHMP(point: 20, hour: 7, minute: 30, period: 'AM'),
  //     },
  //   ),

  //   StoneItem(
  //     stoneId: 2,
  //     work: 'Reading Books',
  //     day_point_time_period: {
  //       0: const PHMP(point: 5, hour: 8, minute: 0, period: 'AM'),
  //       1: const PHMP(point: 10, hour: 8, minute: 30, period: 'AM'),
  //       2: const PHMP(point: 15, hour: 9, minute: 0, period: 'AM'),
  //       3: const PHMP(point: 2, hour: 11, minute: 30, period: 'PM'),
  //     },
  //   ),

  //   StoneItem(
  //     stoneId: 3,
  //     work: 'Learning Flutter',
  //     day_point_time_period: {
  //       0: const PHMP(point: 10, hour: 4, minute: 0, period: 'PM'),
  //       1: const PHMP(point: 15, hour: 4, minute: 30, period: 'PM'),
  //       2: const PHMP(point: 20, hour: 5, minute: 0, period: 'PM'),
  //       3: const PHMP(point: 25, hour: 5, minute: 30, period: 'PM'),
  //     },
  //   ),
  // ];
  @override
  void initState() {
    super.initState();
    db = DatabaseHelper.instance;
    loadAllStones();
  }

  Future<void> loadAllStones() async {
    stones = await db.getAllStones();
    if (!mounted) return;

    setState(() {
      stones = stones;
    });
  }

  List<StoneItem> get sortedStones {
    final result = List<StoneItem>.from(stones);
    final now = DateTime.now();

    switch (selectedSort) {
      case 'Time':
        result.sort((a, b) {
          final aTime = a.getNextSchedule(todayDayIndex, now);
          final bTime = b.getNextSchedule(todayDayIndex, now);

          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;

          return aTime.compareTo(bTime);
        });
        break;

      case 'Work':
        result.sort(
          (a, b) => a.work.toLowerCase().compareTo(b.work.toLowerCase()),
        );
        break;

      case 'Points':
        result.sort((a, b) {
          final aPoints = a.getNextScheduleData(todayDayIndex, now)?.point;
          final bPoints = b.getNextScheduleData(todayDayIndex, now)?.point;

          if (aPoints == null && bPoints == null) return 0;
          if (aPoints == null) return 1;
          if (bPoints == null) return -1;

          return bPoints.compareTo(aPoints);
        });
        break;
    }

    return result;
  }

  void openEditStone(int? stoneId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditStone(stoneId: stoneId)),
    ).then((_) {
      loadAllStones();
    });
  }

  Widget buildStoneCard(StoneItem stone) {
    final now = DateTime.now();

    final nextData = stone.getNextScheduleData(todayDayIndex, now);
    final points = nextData?.point;

    return GestureDetector(
      onTap: () => openEditStone(stone.stoneId),
      onLongPress: () {
        popupDeleteStone(stone.stoneId!);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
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
                      decoration: stone.isCompleted
                          ? TextDecoration.lineThrough
                          : TextDecoration.none,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    stone.getFormattedNextTime(todayDayIndex, now),
                    style: GoogleFonts.quicksand(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            Column(
              children: [
                Text(
                  points == null
                      ? '-- pts'
                      : '${points.toStringAsFixed(0)} pts',
                  style: GoogleFonts.quicksand(
                    color: const Color.fromARGB(255, 79, 173, 255),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Text(
                  stone.getRemainingTime(todayDayIndex, now),
                  style: GoogleFonts.quicksand(
                    color: const Color.fromARGB(255, 255, 221, 100),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void popupDeleteStone(int stoneId) {
    setState(() {
      deletigStoneId = stoneId;
      isDeletePopuped = true;
    });
  }

  Future<void> deleteStoneId() async {
    await db.deleteStone(deletigStoneId!);
  }

  @override
  Widget build(BuildContext context) {
    final displayStones = sortedStones;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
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
                              color: isSelected ? Colors.black : Colors.white,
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

              Expanded(
                child: ListView.builder(
                  itemCount: displayStones.length + 1,
                  itemBuilder: (context, index) {
                    if (index == displayStones.length) {
                      return Column(
                        children: [
                          InkWell(
                            onTap: () {
                              openEditStone(null);
                            },
                            child: Container(
                              height: 70,
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: const Color.fromARGB(255, 62, 148, 195),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(
                                child: Icon(Icons.add, size: 30),
                              ),
                            ),
                          ),

                          const SizedBox(height: 130),
                        ],
                      );
                    }

                    return buildStoneCard(displayStones[index]);
                  },
                ),
              ),
            ],
          ),
        ),
        isDeletePopuped
            ?Positioned(
                left: 30,
                right: 30,
                bottom: 150,
                child: Material(
                  color: Colors.transparent,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(24, 25, 24, 22),
                        decoration: BoxDecoration(
                          color: const Color.fromRGBO(255, 255, 255, 0.08),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withOpacity(0.2),
                            width: 1.2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 25,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Delete Stone?',
                              style: GoogleFonts.quicksand(
                                color: Colors.white,
                                fontSize: 23,
                                fontWeight: FontWeight.bold,
                              ),
                            ),

                            const SizedBox(height: 10),

                            Text(
                              'Are you sure you want to delete this Stone? This action cannot be undone.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.quicksand(
                                color: Colors.white70,
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),

                            const SizedBox(height: 25),

                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () {
                                      setState(() {
                                        isDeletePopuped = false;
                                      });
                                    },
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 48),
                                      foregroundColor: Colors.white,
                                      side: BorderSide(
                                        color: Colors.white.withOpacity(0.3),
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      'Cancel',
                                      style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 12),

                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () async {
                                      await deleteStoneId();

                                      if (!mounted) return;

                                      setState(() {
                                        isDeletePopuped = false;
                                      });

                                      loadAllStones();
                                    },
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 48),
                                      foregroundColor: Colors.redAccent,
                                      side: const BorderSide(
                                        color: Colors.redAccent,
                                        width: 1.5,
                                      ),
                                      backgroundColor: Colors.transparent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    child: Text(
                                      'Delete',
                                      style: GoogleFonts.quicksand(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              )
            : SizedBox(),
      ],
    );
  }
}
