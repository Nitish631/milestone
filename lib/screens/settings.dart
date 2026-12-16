import 'package:flutter/material.dart';

class Settings extends StatelessWidget {
  const Settings({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      color: Colors.cyan,
      child: const Center(
        child: Text(
          'Settings Screen',
          style: TextStyle(fontSize: 25),
        ),
      ),
    );
  }
}
