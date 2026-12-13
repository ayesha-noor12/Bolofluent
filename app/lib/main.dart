import 'package:flutter/material.dart';

import 'features/home/home_screen.dart';

void main() {
  runApp(const BoloFluentApp());
}

class BoloFluentApp extends StatelessWidget {
  const BoloFluentApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bolo Fluent',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),   // simple purple theme
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}