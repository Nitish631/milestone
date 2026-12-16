
// import 'package:flutter/material.dart';
// import 'package:milestone/dummy/routine_widget.dart';
// import 'package:milestone/storage/database.dart';

// class Home extends StatefulWidget {
//   const Home({super.key});

//   @override
//   State<Home> createState() => _HomeState();
// }

// class _HomeState extends State<Home> {
//   late PageController pageController;

//   int currentIndex = 0;

//   late Routine routine;

//   bool isLoading = true;

//   @override
//   void initState() {
//     super.initState();

//     pageController = PageController(
//       viewportFraction: 0.71,
//       initialPage: 0,
//     );

//     _loadRoutine();
//   }

//   // ==================== LOAD ROUTINE ====================

  
// Future<void> _loadRoutine() async {
//   try {
//     final routines = await AppDatabase.instance.getAllRoutines();

//     if (!mounted) return;

//     setState(() {
//       routine = routines.isEmpty
//           ? const Routine()
//           : routines.first;

//       isLoading = false;
//     });
//   } catch (e) {
//     if (!mounted) return;

//     setState(() {
//       isLoading = false;
//     });

//     ScaffoldMessenger.of(context).showSnackBar(
//       SnackBar(content: Text('Database error: $e')),
//     );
//   }
// }


//   // ==================== CARD CLICK ====================

//   Future<void> _onCardTapped(int index) async {
//     if (index == routine.stones.length) {
//       // Last card: Add new stone.
//       await _manageStone();
//     } else {
//       // Existing card: Edit or delete stone.
//       await _manageStone(index: index);
//     }
//   }

//   // ==================== ADD / UPDATE / DELETE ====================

//   Future<void> _manageStone({int? index}) async {
//     final Stone? existingStone =
//         index == null ? null : routine.stones[index];

//     final result = await _showStoneDialog(existingStone);

//     if (result == null) return;

//     try {
//       final updatedStones = List<Stone>.from(routine.stones);

//       if (result.delete) {
//         updatedStones.removeAt(index!);
//       } else if (index == null) {
//         updatedStones.add(result.stone!);
//       } else {
//         updatedStones[index] = result.stone!;
//       }

//       final updatedRoutine = Routine(
//         routineId: routine.routineId,
//         stones: updatedStones,
//       );

//       await AppDatabase.instance.updateRoutine(updatedRoutine);

//       final refreshedRoutine =
//           await AppDatabase.instance.getRoutineById(
//         routine.routineId!,
//       );

//       if (!mounted || refreshedRoutine == null) return;

//       setState(() {
//         routine = refreshedRoutine;

//         if (currentIndex > routine.stones.length) {
//           currentIndex = routine.stones.length;
//         }
//       });

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(
//           content: Text(
//             result.delete
//                 ? 'Stone deleted'
//                 : index == null
//                     ? 'Stone added'
//                     : 'Stone updated',
//           ),
//         ),
//       );
//     } catch (e) {
//       if (!mounted) return;

//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text('Operation failed: $e')),
//       );
//     }
//   }

//   // ==================== STONE DIALOG ====================

//   Future<_StoneDialogResult?> _showStoneDialog(
//     Stone? existingStone,
//   ) async {
//     final goalController = TextEditingController(
//       text: existingStone?.goal ?? '',
//     );

//     final pointsController = TextEditingController(
//       text: existingStone?.points.toString() ?? '',
//     );

//     final timeController = TextEditingController(
//       text: existingStone?.time ?? '',
//     );

//     final result = await showDialog<_StoneDialogResult>(
//       context: context,
//       builder: (dialogContext) {
//         return AlertDialog(
//           title: Text(
//             existingStone == null ? 'Add Stone' : 'Edit Stone',
//           ),
//           content: SingleChildScrollView(
//             child: Column(
//               mainAxisSize: MainAxisSize.min,
//               children: [
//                 TextField(
//                   controller: goalController,
//                   decoration: const InputDecoration(
//                     labelText: 'Goal',
//                     hintText: 'Study Python',
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 TextField(
//                   controller: pointsController,
//                   keyboardType: const TextInputType.numberWithOptions(
//                     decimal: true,
//                   ),
//                   decoration: const InputDecoration(
//                     labelText: 'Points',
//                     hintText: '10',
//                   ),
//                 ),
//                 const SizedBox(height: 12),
//                 TextField(
//                   controller: timeController,
//                   decoration: const InputDecoration(
//                     labelText: 'Time',
//                     hintText: '05:00 AM',
//                   ),
//                 ),
//               ],
//             ),
//           ),
//           actions: [
//             if (existingStone != null)
//               TextButton(
//                 onPressed: () {
//                   Navigator.pop(
//                     dialogContext,
//                     const _StoneDialogResult(delete: true),
//                   );
//                 },
//                 child: const Text(
//                   'Delete',
//                   style: TextStyle(color: Colors.red),
//                 ),
//               ),
//             TextButton(
//               onPressed: () => Navigator.pop(dialogContext),
//               child: const Text('Cancel'),
//             ),
//             ElevatedButton(
//               onPressed: () {
//                 final goal = goalController.text.trim();
//                 final points = double.tryParse(
//                   pointsController.text.trim(),
//                 );
//                 final time = timeController.text.trim();

//                 if (goal.isEmpty || points == null || time.isEmpty) {
//                   ScaffoldMessenger.of(context).showSnackBar(
//                     const SnackBar(
//                       content: Text('Please enter valid information.'),
//                     ),
//                   );
//                   return;
//                 }

//                 Navigator.pop(
//                   dialogContext,
//                   _StoneDialogResult(
//                     stone: Stone(
//                       goalId: existingStone?.goalId,
//                       routineId: routine.routineId,
//                       goal: goal,
//                       points: points,
//                       time: time,
//                     ),
//                   ),
//                 );
//               },
//               child: const Text('Save'),
//             ),
//           ],
//         );
//       },
//     );

//     goalController.dispose();
//     pointsController.dispose();
//     timeController.dispose();

//     return result;
//   }

//   // ==================== DISPOSE ====================

//   @override
//   void dispose() {
//     pageController.dispose();
//     super.dispose();
//   }

//   // ==================== BUILD ====================

//   @override
//   Widget build(BuildContext context) {
//     if (isLoading) {
//       return const Scaffold(
//         body: Center(
//           child: CircularProgressIndicator(),
//         ),
//       );
//     }

//     return Scaffold(
//         resizeToAvoidBottomInset: false,
//       body: Container(
//         height: double.infinity,
//         width: double.infinity,
//         padding: const EdgeInsets.only(
//           top: 50,
//           bottom: 20,
//         ),
//         color: const Color.fromARGB(255, 42, 67, 66),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//           children: [
//             const SizedBox(height: 40),

//             Expanded(
//               flex: 8,
//               child: PageView.builder(
//                 controller: pageController,
//                 itemCount: routine.stones.length + 1,
//                 onPageChanged: (index) {
//                   setState(() {
//                     currentIndex = index;
//                   });
//                 },
//                 itemBuilder: (context, index) {
//                   return AnimatedBuilder(
//                     animation: pageController,
//                     builder: (context, child) {
//                       double page = currentIndex.toDouble();

//                       if (pageController.hasClients &&
//                           pageController.position.hasContentDimensions) {
//                         page = pageController.page ??
//                             currentIndex.toDouble();
//                       }

//                       final difference = (page - index).abs();

//                       final scale = (1 - difference * 0.3)
//                           .clamp(0.3, 1.0);

//                       return Center(
//                         child: Transform.scale(
//                           scale: scale,
//                           child: child,
//                         ),
//                       );
//                     },
//                     child: buildRoutineWidget(
//                       index,
//                       routine.stones,
//                       _onCardTapped,
//                     ),
//                   );
//                 },
//               ),
//             ),

//             const SizedBox(height: 40),

//             Expanded(
//               flex: 4,
//               child: Container(
//                 margin: const EdgeInsets.only(
//                   left: 30,
//                   right: 30,
//                   bottom: 0,
//                   top: 20,
//                 ),
//                 height: double.infinity,
//                 width: double.infinity,
//                 decoration: BoxDecoration(
//                   color: const Color.fromARGB(255, 196, 247, 245),
//                   borderRadius: BorderRadius.circular(25),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }

// // ==================== DIALOG RESULT ====================

// class _StoneDialogResult {
//   final Stone? stone;
//   final bool delete;

//   const _StoneDialogResult({
//     this.stone,
//     this.delete = false,
//   });
// }
