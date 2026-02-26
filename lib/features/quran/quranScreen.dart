import 'package:flutter/material.dart';

class Quranscreen extends StatelessWidget {
  const Quranscreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
        backgroundColor: Colors.white,
      body: Center(
        child: Text(
          "Welcome to Quranscreen 🎉",
          style: TextStyle(fontSize: 22, color: Colors.black),
        ),
      ),
    );
  }
}