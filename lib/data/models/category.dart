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
    name: 'Islamic',
    emoji: '☪️',
    cardColor: Color(0xFFA8C5DA),
    iconColor: Color(0xFF2D6A4F),
    description: 'Prayers, Quran, Dhikr & more',
  ),
  Category(
    id: 'studies',
    name: 'Studies',
    emoji: '📖',
    cardColor: Color(0xFFD4B896),
    iconColor: Color(0xFF7B5E3A),
    description: 'Learning & academic goals',
  ),
  Category(
    id: 'important',
    name: 'Most Important',
    emoji: '⏱️',
    cardColor: Color(0xFFE9A825),
    iconColor: Color(0xFF7A4F00),
    description: 'Top priority tasks',
  ),
  Category(
    id: 'health',
    name: 'Health & Self Care',
    emoji: '🤲',
    cardColor: Color(0xFFB0B0B0),
    iconColor: Color(0xFF3A3A3A),
    description: 'Wellness & personal care',
  ),
];