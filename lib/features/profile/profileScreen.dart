import 'package:flutter/material.dart';

class Profilescreen extends StatelessWidget {
  const Profilescreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
       backgroundColor: Colors.white,

      body: Center(
        child: Text(
          "Welcome to Profilescreen 🎉",
          style: TextStyle(fontSize: 22),
        ),
      ),
    );
  }
}