import 'package:flutter/material.dart';

class Alarmescreen extends StatelessWidget {
  const Alarmescreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
        backgroundColor: Colors.white,
      body: Center(
        child: Text(
          "Welcome to Alarmescreen 🎉",
          style: TextStyle(fontSize: 22, color: Colors.black),
        ),
      ),
    );
  }
}