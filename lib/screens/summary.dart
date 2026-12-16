import 'package:flutter/material.dart';

class Summary extends StatelessWidget {
  const Summary({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Colors.amber,
      padding: const EdgeInsets.all(20),
      child: const Center(
        child: Text(
          'Summary Screen',
          style: TextStyle(fontSize: 25),
        ),
      ),
    );
  }
}