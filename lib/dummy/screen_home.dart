// import 'package:flutter/material.dart';
// import 'package:flutter/gestures.dart';
// import 'package:milestone/screens/stone_selection.dart';
// import 'package:milestone/storage/database.dart';

// class Routine {
//   final int routineId;
//   final List<Stone> stones;

//   const Routine({required this.routineId, required this.stones});
// }

// class Home extends StatefulWidget {
//   const Home({super.key});

//   @override
//   State<Home> createState() => _HomeState();
// }

// class _HomeState extends State<Home> {
//   late PageController pageController;

//   // Switching thresholds
//   final double velocityThreshold = 700;
//   final double slowDragThreshold = 0.30;

//   // Gesture tracking
//   VelocityTracker? velocityTracker;

//   double pullDistance = 0;
//   double startPagePixels = 0;

//   int startRoutineIndex = 0;

//   bool isPullingRoutine = false;
//   bool isFinishingPull = false;

//   int currentIndex = 0;

//   // Temporary dummy routines
//   final List<Routine> routines = [
//     const Routine(routineId: 1, stones: []),
//     const Routine(routineId: 2, stones: []),
//     const Routine(routineId: 3, stones: []),
//   ];

//   final List<String> dayOptions = [
//     'Ordinary',
//     'Monday',
//     'Tuesday',
//     'Wednesday',
//     'Thursday',
//     'Friday',
//     'Saturday',
//     'Sunday',
//   ];

//   String selectedDay = 'Ordinary';

//   void yourFunction(int day) {
//     // Implement your function logic here
//     // print('Selected day: $day');
//   }

//   void onDaySelected(int day) {
//     setState(() {
//       selectedDay = dayOptions[day];
//     });

//     if (day == 0) {
//       yourFunction(0);
//     } else {
//       yourFunction(day);
//     }
//   }

//   void showDaySelectionDialog() {
//     showDialog(
//       context: context,
//       builder: (context) {
//         return StatefulBuilder(
//           builder: (context, setDialogState) {
//             return AlertDialog(
//               backgroundColor: const Color.fromARGB(255, 54, 56, 68),
//               title: const Text(
//                 'Select Day',
//                 style: TextStyle(color: Colors.white),
//               ),
//               content: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: dayOptions.map((day) {
//                   return RadioListTile<String>(
//                     title: Text(
//                       day,
//                       style: const TextStyle(color: Colors.white),
//                     ),
//                     value: day,
//                     groupValue: selectedDay,
//                     activeColor: Colors.tealAccent,
//                     onChanged: (value) {
//                       if (value != null) {
//                         setDialogState(() {
//                           selectedDay = value;
//                         });

//                         onDaySelected(dayOptions.indexOf(value));
//                         Navigator.pop(context);
//                       }
//                     },
//                   );
//                 }).toList(),
//               ),
//             );
//           },
//         );
//       },
//     );
//   }

//   @override
//   void initState() {
//     super.initState();
//     pageController = PageController();
//   }

//   @override
//   void dispose() {
//     pageController.dispose();
//     super.dispose();
//   }

//   // ================= POINTER EVENTS =================

//   void handlePointerDown(PointerDownEvent event) {
//     if (isFinishingPull) return;

//     velocityTracker = VelocityTracker.withKind(event.kind);

//     velocityTracker!.addPosition(event.timeStamp, event.position);
//   }

//   void handlePointerMove(PointerMoveEvent event) {
//     velocityTracker?.addPosition(event.timeStamp, event.position);
//   }

//   void handlePointerUp(PointerUpEvent event) {
//     velocityTracker?.addPosition(event.timeStamp, event.position);

//     if (!isPullingRoutine || isFinishingPull) {
//       velocityTracker = null;
//       return;
//     }

//     final velocity = velocityTracker?.getVelocity().pixelsPerSecond.dy ?? 0;

//     final screenHeight = MediaQuery.of(context).size.height;

//     final distanceThreshold = screenHeight * slowDragThreshold;

//     int targetIndex = startRoutineIndex;

//     // FAST DRAG: Determine using velocity
//     if (velocity.abs() >= velocityThreshold) {
//       // Fast upward flick at the bottom
//       if (pullDistance > 0 && velocity < 0) {
//         targetIndex++;
//       }
//       // Fast downward flick at the top
//       else if (pullDistance < 0 && velocity > 0) {
//         targetIndex--;
//       }
//     }
//     // SLOW DRAG: Determine using distance
//     else {
//       // Slow upward drag at the bottom
//       if (pullDistance >= distanceThreshold) {
//         targetIndex++;
//       }
//       // Slow downward drag at the top
//       else if (pullDistance <= -distanceThreshold) {
//         targetIndex--;
//       }
//     }

//     // Prevent invalid routine indexes
//     if (targetIndex < 0 || targetIndex >= routines.length) {
//       targetIndex = startRoutineIndex;
//     }

//     velocityTracker = null;

//     finishRoutineTransition(targetIndex);
//   }

//   void handlePointerCancel(PointerCancelEvent event) {
//     velocityTracker = null;

//     if (isPullingRoutine && !isFinishingPull) {
//       finishRoutineTransition(startRoutineIndex);
//     }
//   }

//   // ================= ROUTINE TRANSITION =================

//   void finishRoutineTransition(int targetIndex) {
//     if (!pageController.hasClients) return;

//     isFinishingPull = true;

//     pageController
//         .animateToPage(
//           targetIndex,
//           duration: const Duration(milliseconds: 350),
//           curve: Curves.easeOutCubic,
//         )
//         .whenComplete(() {
//           isPullingRoutine = false;
//           isFinishingPull = false;
//           pullDistance = 0;
//         });
//   }

//   void updateRoutinePosition() {
//     if (!pageController.hasClients) return;

//     final position = pageController.position;

//     final targetPixels = startPagePixels + pullDistance;

//     final clampedPixels = targetPixels.clamp(
//       position.minScrollExtent,
//       position.maxScrollExtent,
//     );

//     pageController.jumpTo(clampedPixels);
//   }

//   // ================= LIST SCROLL HANDLING =================

//   bool handleStoneScroll(ScrollNotification notification, int routineIndex) {
//     if (notification.depth != 0 ||
//         isFinishingPull ||
//         !pageController.hasClients) {
//       return false;
//     }

//     if (notification.metrics.axis != Axis.vertical) {
//       return false;
//     }

//     if (notification is OverscrollNotification) {
//       final overscroll = notification.overscroll;

//       final targetIndex = overscroll > 0 ? routineIndex + 1 : routineIndex - 1;

//       if (targetIndex < 0 || targetIndex >= routines.length) {
//         return false;
//       }

//       if (!isPullingRoutine) {
//         isPullingRoutine = true;
//         startRoutineIndex = routineIndex;
//         startPagePixels = pageController.position.pixels;
//         pullDistance = 0;
//       }

//       pullDistance += overscroll;
//       updateRoutinePosition();
//     } else if (notification is ScrollUpdateNotification && isPullingRoutine) {
//       final delta = notification.scrollDelta ?? 0;

//       if (pullDistance > 0 && delta < 0) {
//         pullDistance += delta;

//         if (pullDistance <= 0) {
//           pullDistance = 0;
//           isPullingRoutine = false;
//         }

//         updateRoutinePosition();
//       } else if (pullDistance < 0 && delta > 0) {
//         pullDistance += delta;

//         if (pullDistance >= 0) {
//           pullDistance = 0;
//           isPullingRoutine = false;
//         }

//         updateRoutinePosition();
//       }
//     }

//     return false;
//   }

//   void openStoneSelect(int routineId) {
//     Navigator.push(
//       context,
//       MaterialPageRoute(
//         builder: (context) => StoneSelect(routineId: routineId),
//       ),
//     );
//   }

//   Widget buildStoneCard(Stone stone) {
//     return Container(
//       decoration: BoxDecoration(
//         color: Colors.white,
//         borderRadius: BorderRadius.circular(18),
//       ),
//       padding: const EdgeInsets.all(12),
//       child: Column(
//         mainAxisAlignment: MainAxisAlignment.center,
//         children: [
//           const Icon(Icons.diamond, size: 30, color: Colors.teal),
//           const SizedBox(height: 10),
//           Text(
//             stone.goal,
//             textAlign: TextAlign.center,
//             maxLines: 2,
//             overflow: TextOverflow.ellipsis,
//           ),
//           const SizedBox(height: 5),
//           Text(
//             '${stone.points} points',
//             style: const TextStyle(color: Colors.grey),
//           ),
//         ],
//       ),
//     );
//   }

//   Widget buildAddStoneCard(int routineId) {
//     return GestureDetector(
//       onTap: () {
//         openStoneSelect(routineId);
//       },
//       child: Container(
//         height: 100,
//         margin: const EdgeInsets.only(bottom: 15),
//         decoration: BoxDecoration(
//           color: Colors.white.withOpacity(0.15),
//           borderRadius: BorderRadius.circular(18),
//           border: Border.all(color: Colors.white70, width: 1.5),
//         ),
//         child: const Center(
//           child: Icon(Icons.add, color: Colors.white, size: 40),
//         ),
//       ),
//     );
//   }

//   Widget buildRoutineWidget(Routine routine, int routineIndex) {
//     return Container(
//       decoration: const BoxDecoration(color: Color(0xFF2A4342)),
//       margin: const EdgeInsets.only(top: 1),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Expanded(
//             flex: 1,
//             child: Container(
//               height: 60,
//               width: double.infinity,
//               padding: const EdgeInsets.symmetric(horizontal: 15),
//               color: const Color.fromARGB(255, 54, 56, 68),
//               child: Row(
//                 children: [
//                   // Selected day
//                   Expanded(
//                     child: Text(
//                       selectedDay,
//                       style: const TextStyle(
//                         color: Colors.white,
//                         fontSize: 23,
//                         fontWeight: FontWeight.bold,
//                       ),
//                     ),
//                   ),

//                   // Open selection dialog
//                   IconButton(
//                     onPressed: showDaySelectionDialog,
//                     icon: const Icon(
//                       Icons.arrow_drop_down_circle_outlined,
//                       color: Colors.tealAccent,
//                       size: 28,
//                     ),
//                   ),
//                 ],
//               ),
//             ),
//           ),

//           const SizedBox(height: 5),

//           Expanded(
//             flex: 9,
//             child: NotificationListener<ScrollNotification>(
//               onNotification: (notification) {
//                 return handleStoneScroll(notification, routineIndex);
//               },
//               child: ListView.builder(
//                 key: PageStorageKey<int>(routine.routineId),
//                 itemCount: routine.stones.length + 1,
//                 padding: const EdgeInsets.all(5),
//                 physics: const AlwaysScrollableScrollPhysics(
//                   parent: ClampingScrollPhysics(),
//                 ),
//                 itemBuilder: (context, index) {
//                   if (index == routine.stones.length) {
//                     return buildAddStoneCard(routine.routineId);
//                   }

//                   return Padding(
//                     padding: const EdgeInsets.only(bottom: 15),
//                     child: buildStoneCard(routine.stones[index]),
//                   );
//                 },
//               ),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Listener(
//       onPointerDown: handlePointerDown,
//       onPointerMove: handlePointerMove,
//       onPointerUp: handlePointerUp,
//       onPointerCancel: handlePointerCancel,
//       child: Container(
//         color: const Color.fromARGB(255, 174, 174, 174),
//         child: PageView.builder(
//           controller: pageController,
//           scrollDirection: Axis.vertical,
//           physics: const NeverScrollableScrollPhysics(),
//           itemCount: routines.length,
//           onPageChanged: (index) {
//             setState(() {
//               currentIndex = index;
//             });
//           },
//           itemBuilder: (context, index) {
//             return buildRoutineWidget(routines[index], index);
//           },
//         ),
//       ),
//     );
//   }
// }
