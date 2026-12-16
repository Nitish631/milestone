// import 'package:flutter/material.dart';
// import 'package:milestone/storage/database.dart';

// Widget buildRoutineWidget(int index,List<Stone>items,Function(int) _onCardTapped) {
//   return InkWell(
//     onTap: () => _onCardTapped(index),
//     borderRadius: BorderRadius.circular(25),
//     child: Container(
//       margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
//       decoration: BoxDecoration(
//         color: index == items.length ? Colors.tealAccent :Color.fromARGB(37, 255, 255, 255),
//         borderRadius: BorderRadius.circular(25),
//       ),
//       child: index == items.length
//           ? const Center(
//               child: Column(
//                 mainAxisSize: MainAxisSize.min,
//                 children: [
//                   Icon(Icons.add_circle_outline, size: 48),
//                   SizedBox(height: 12),
//                   Text('Add new', style: TextStyle(fontSize: 24)),
//                 ],
//               ),
//             )
//           : null,
//     ),
//   );
// }
