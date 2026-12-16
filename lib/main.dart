import 'package:flutter/material.dart';
import 'package:milestone/screens/main_page.dart' show MainPage;
import 'package:milestone/storage/database.dart';

void main() {
  DatabaseHelper db=DatabaseHelper.instance;
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'milestone',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: MainPage(),
    );
  }
}

