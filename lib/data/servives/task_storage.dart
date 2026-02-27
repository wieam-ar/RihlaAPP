import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

class TaskStorage {
  static const String _prefix = 'rihla_tasks_';

  /// Key format: rihla_tasks_{categoryId}_{year}_{month}_{day}
  static String _key(String categoryId, int year, int month, int day) =>
      '${_prefix}${categoryId}_${year}_${month}_${day}';

  static Future<List<Task>> loadTasks(
      String categoryId, int year, int month, int day) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(categoryId, year, month, day);
    final raw = prefs.getString(key);
    if (raw == null) return [];
    final List decoded = jsonDecode(raw);
    return decoded.map((e) => Task.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  static Future<void> saveTasks(
      String categoryId, int year, int month, int day, List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(categoryId, year, month, day);
    await prefs.setString(key, jsonEncode(tasks.map((t) => t.toMap()).toList()));
  }

  /// Returns a map of day -> task count for a given category + month
  static Future<Map<int, int>> taskCountForMonth(
      String categoryId, int year, int month) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> result = {};
    final daysInMonth = DateTimeHelper.daysInMonth(year, month);
    for (int d = 1; d <= daysInMonth; d++) {
      final key = _key(categoryId, year, month, d);
      final raw = prefs.getString(key);
      if (raw != null) {
        final List decoded = jsonDecode(raw);
        result[d] = decoded.length;
      }
    }
    return result;
  }

  /// Returns a map of day -> done count for a given category + month
  static Future<Map<int, int>> doneCountForMonth(
      String categoryId, int year, int month) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> result = {};
    final daysInMonth = DateTimeHelper.daysInMonth(year, month);
    for (int d = 1; d <= daysInMonth; d++) {
      final key = _key(categoryId, year, month, d);
      final raw = prefs.getString(key);
      if (raw != null) {
        final List decoded = jsonDecode(raw);
        result[d] = decoded.where((e) => e['isDone'] == true).length;
      }
    }
    return result;
  }
}

class DateTimeHelper {
  static int daysInMonth(int year, int month) {
    return DateTime(year, month + 1, 0).day;
  }
}