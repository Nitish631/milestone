
import 'package:flutter/material.dart';

class StoneSelect extends StatelessWidget {
  final int routineId;

  const StoneSelect({
    super.key,
    required this.routineId,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Stone'),
      ),
      body: Center(
        child: Text(
          'Select a Stone for Routine $routineId',
          style: const TextStyle(fontSize: 20),
        ),
      ),
    );
  }
  
}
