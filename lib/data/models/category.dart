import 'package:flutter/material.dart';

class Category {
  final String id;
  final String name;
  final String emoji;
  final Color cardColor;
  final Color iconColor;
  final String description;

  const Category({
    required this.id,
    required this.name,
    required this.emoji,
    required this.cardColor,
    required this.iconColor,
    required this.description,
  });
}

final List<Category> appCategories = [
  Category(
    id: 'islamic',
    name: 'العبادات والذكر',
    emoji: '☪️',
    cardColor: const Color(0xFFA8C5DA),
    iconColor: const Color(0xFF1C5340),
    description: 'الأذكار والصلوات وتلاوة القرآن',
  ),
  Category(
    id: 'studies',
    name: 'طلب العلم والدراسة',
    emoji: '📖',
    cardColor: const Color(0xFFD4B896),
    iconColor: const Color(0xFF7B5E3A),
    description: 'متابعة أهدافك الدراسية والعلمية',
  ),
  Category(
    id: 'important',
    name: 'المهام العاجلة',
    emoji: '⏱️',
    cardColor: const Color(0xFFE9A825),
    iconColor: const Color(0xFF7A4F00),
    description: 'أهم الأولويات والمهام اليومية',
  ),
  Category(
    id: 'health',
    name: 'الصحة والعناية',
    emoji: '🤲',
    cardColor: const Color(0xFFB0B0B0),
    iconColor: const Color(0xFF3A3A3A),
    description: 'الرياضة والعناية بالصحة والجسد',
  ),
];
