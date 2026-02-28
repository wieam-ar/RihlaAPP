import 'package:flutter/material.dart';
import 'package:rihla_app/features/alarme/alarmeScreen.dart';
import 'package:rihla_app/features/dashboard/HomeScreen.dart';
import 'package:rihla_app/features/profile/profileScreen.dart';
import 'package:rihla_app/features/quran/quranScreen.dart';
import 'package:rihla_app/features/todolist/todolistScreen.dart';

const primaryColor = Color(0xFF2F6F5E);
const _bgColor = Color.fromARGB(255, 255, 255, 255);
const _labelColor = Color(0xFF1A3D35);
const _hintColor = Color(0xFF9DB5AF);

// ── MAIN WRAPPER ─────────────────────────────────────────────────────────────

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = const [
    HomeScreen(categories: [],),
    Alarmescreen(),
    Quranscreen(),
    Todolistscreen(),
    Profilescreen(),
  ];

  final List<IconData> _icons = [
    Icons.home_rounded,
    Icons.access_time_rounded,
    Icons.auto_awesome_outlined,
    Icons.format_list_bulleted_rounded,
    Icons.person_outline_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: primaryColor,
          borderRadius: BorderRadius.circular(30),
          boxShadow: [
            BoxShadow(
              color: primaryColor.withOpacity(0.35),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_icons.length, (index) {
            final isSelected = _selectedIndex == index;
            return GestureDetector(
              onTap: () => setState(() => _selectedIndex = index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeInOut,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: isSelected
                      ? Colors.white.withOpacity(0.18)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  _icons[index],
                  color: Colors.white,
                  size: 24,
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}