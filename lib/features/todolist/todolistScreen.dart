import 'package:flutter/material.dart';

class Todolistscreen extends StatelessWidget {
  const Todolistscreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
        backgroundColor: Colors.white,

      body: Center(
        child: Text(
          "Welcome to Todolistscreen 🎉",
          style: TextStyle(fontSize: 22, color: Colors.black),
        ),
      ),
    );
  }
}