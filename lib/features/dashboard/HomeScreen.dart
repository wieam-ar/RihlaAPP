import 'package:flutter/material.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Colors.white,

      body: Center(
        child: Text(
          "Welcome to Home 🎉",
          style: TextStyle(fontSize: 22, color: Colors.black),
        ),
      ),
    );
  }
}