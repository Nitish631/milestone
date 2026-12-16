import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milestone/DTOs/goal.dart';
import 'package:milestone/screens/edit_goal.dart';
import 'package:milestone/storage/database.dart';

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

  // late List<GoalItem> goals = [
  //   GoalItem(
  //     goalId: 1,
  //     goal: 'Complete Flutter Project',
  //     reminderDate: DateTime(2026, 12, 16),
  //     points: 100,
  //   ),
  //   GoalItem(
  //     goalId: 2,
  //     goal: 'Learn Machine Learning',
  //     reminderDate: DateTime(2027, 3, 20),
  //     points: 200,
  //   ),
  //   GoalItem(
  //     goalId: 3,
  //     goal: 'Participate in Hackathon',
  //     reminderDate: DateTime(2027, 5, 10),
  //     points: 150,
  //   ),
  //   GoalItem(
  //     goalId: 4,
  //     goal: 'Complete College Project',
  //     reminderDate: DateTime(2027, 2, 5),
  //     points: 250,
  //   ),
  // ];

  @override
  void initState() {
    db = DatabaseHelper.instance;
    super.initState();
    loadAllGoals();
  }

  Future<void>loadAllGoals()async{
    goals=await db.getAllGoals();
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
      setState(() {});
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
              onChanged: (value) {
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
          color: const Color(0xFF2A4342),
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
                child: displayGoals.isEmpty
                    ? Center(
                        child: Text(
                          'No Goals Available',
                          style: GoogleFonts.quicksand(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
                        ),
                      )
                    : ListView.builder(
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
                                      color: const Color.fromARGB(
                                        255,
                                        62,
                                        148,
                                        195,
                                      ),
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
                bottom: 270,
                child: Container(
                  padding: const EdgeInsets.all(30),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 28, 29, 37),
                    borderRadius: BorderRadius.circular(15),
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

                      const SizedBox(height: 12),

                      Text(
                        'Are you sure you want to delete this Stone?',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.quicksand(
                          color: Colors.white70,
                          fontSize: 16,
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
                              child: Text(
                                'Cancel',
                                style: GoogleFonts.quicksand(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                setState(() {
                                  deleteGoalId();
                                  isPopupedDelete = false;
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.redAccent,
                                foregroundColor: Colors.white,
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
              )
            : const SizedBox(),
      ],
    );
  }
}
