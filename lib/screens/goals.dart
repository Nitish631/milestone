import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/goal.dart';
import 'package:milestone/screens/edit_goal.dart';
import 'package:milestone/storage/database.dart';
import 'dart:ui';

class Goals extends StatefulWidget {
  const Goals({super.key});

  @override
  State<Goals> createState() => _GoalPageState();
}

class _GoalPageState extends State<Goals> {
  String selectedSort = 'Date';
  bool isPopupedDelete = false;
  late int deletingGoalId;
  late DatabaseHelper db;

  List<GoalItem> goals = [];

  @override
  void initState() {
    super.initState();
    db = DatabaseHelper.instance;
    loadAllGoals();
  }

  Future<void> loadAllGoals() async {
    goals = await db.getAllGoals();
    if (!mounted) return;
    setState(() {
      goals = goals;
    });
  }

  Future<void> storeCompletedGoal(int goalId) async {
    final goal = await db.getGoalById(goalId);
    if (goal != null) {
      goal.isCompleted = true;
      await db.updateGoal(goal);
    }
  }

  Future<void> updateCompletion(GoalItem goal, bool? value) async {
    if (value == null) return;

    final now = DateTime.now();

    if (goal.reminderDate.isBefore(now)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('This goal has expired.')));
      return;
    }

    setState(() {
      goal.isCompleted = value;
    });

    if (value) {
      await storeCompletedGoal(goal.goalId!);
    }
  }

  Future<void> deleteGoalId() async {
    await db.deleteGoal(goalId: deletingGoalId);
  }

  List<GoalItem> get sortedGoals {
    final result = List<GoalItem>.from(goals);

    switch (selectedSort) {
      case 'Date':
        result.sort((a, b) {
          return a.reminderDate.compareTo(b.reminderDate);
        });
        break;

      case 'Goal':
        result.sort(
          (a, b) => a.goal.toLowerCase().compareTo(b.goal.toLowerCase()),
        );
        break;

      case 'Points':
        result.sort((a, b) => b.points.compareTo(a.points));
        break;
    }

    return result;
  }

  void openGoalEdit(int? goalId) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => GoalEdit(goalId: goalId)),
    ).then((_) {
      loadAllGoals();
    });
  }

  void popupDeleteGoal(int goalId) {
    setState(() {
      deletingGoalId = goalId;
      isPopupedDelete = true;
    });
  }

  Widget buildGoalCard(GoalItem goal) {
    return GestureDetector(
      onTap: () => openGoalEdit(goal.goalId),
      onLongPress: () => popupDeleteGoal(goal.goalId!),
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
                    goal.goal,
                    style: GoogleFonts.quicksand(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    goal.formattedDate,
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
                  goal.points.toStringAsFixed(0) + ' pts',
                  style: GoogleFonts.quicksand(
                    color: const Color.fromARGB(255, 79, 173, 255),
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  goal.remainingTime,
                  style: GoogleFonts.quicksand(
                    color: const Color.fromARGB(255, 255, 221, 100),
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(width: 10),

            Checkbox(
              value: goal.isCompleted,
              activeColor: Colors.tealAccent,
              checkColor: Colors.black,
              side: const BorderSide(color: Colors.white70, width: 1.5),
              onChanged: goal.isCompleted
                  ? (value) {}
                  : (value) {
                      updateCompletion(goal, value);
                    },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final displayGoals = sortedGoals;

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
                'Yearly Goals',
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
                      children: ['Date', 'Goal', 'Points'].map((sort) {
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
                  itemCount: displayGoals.length + 1,
                  itemBuilder: (context, index) {
                    if (index == displayGoals.length) {
                      return Column(
                        children: [
                          InkWell(
                            onTap: () {
                              openGoalEdit(null);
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

                    return buildGoalCard(displayGoals[index]);
                  },
                ),
              ),
            ],
          ),
        ),
        isPopupedDelete
            ? Positioned(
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
                                        isPopupedDelete = false;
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
                                      await deleteGoalId();

                                      if (!mounted) return;

                                      setState(() {
                                        isPopupedDelete = false;
                                      });

                                      loadAllGoals();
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
