import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

class TaskStorage {
  static const String _prefix = 'rihla_tasks_';

  // UID du user connecté — 'guest' si pas connecté
  static String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? 'guest';

  // Clé unique par user + catégorie + date
  static String _key(String categoryId, int year, int month, int day) =>
      '${_prefix}${_uid}_${categoryId}_${year}_${month}_$day';

  // ─── Load ──────────────────────────────────────────────────────────────────
  static Future<List<Task>> loadTasks(
      String categoryId, int year, int month, int day) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(categoryId, year, month, day));
    if (raw == null) return [];
    final List decoded = jsonDecode(raw);
    return decoded
        .map((e) => Task.fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  // ─── Save ──────────────────────────────────────────────────────────────────
  static Future<void> saveTasks(
      String categoryId, int year, int month, int day, List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key(categoryId, year, month, day),
      jsonEncode(tasks.map((t) => t.toMap()).toList()),
    );
  }

  // ─── Task count per day for a month ───────────────────────────────────────
  static Future<Map<int, int>> taskCountForMonth(
      String categoryId, int year, int month) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> result = {};
    final days = DateTimeHelper.daysInMonth(year, month);
    for (int d = 1; d <= days; d++) {
      final raw = prefs.getString(_key(categoryId, year, month, d));
      if (raw != null) {
        result[d] = (jsonDecode(raw) as List).length;
      }
    }
    return result;
  }

  // ─── Done count per day for a month ───────────────────────────────────────
  static Future<Map<int, int>> doneCountForMonth(
      String categoryId, int year, int month) async {
    final prefs = await SharedPreferences.getInstance();
    final Map<int, int> result = {};
    final days = DateTimeHelper.daysInMonth(year, month);
    for (int d = 1; d <= days; d++) {
      final raw = prefs.getString(_key(categoryId, year, month, d));
      if (raw != null) {
        final List decoded = jsonDecode(raw);
        final done = decoded.where((e) => e['isDone'] == true).length;
        if (done > 0) result[d] = done;
      }
    }
    return result;
  }

  // ─── Today's progress for a category ─────────────────────────────────────
  static Future<Map<String, int>> getTodayProgress(String categoryId) async {
    final now = DateTime.now();
    final tasks =
        await loadTasks(categoryId, now.year, now.month, now.day);
    return {
      'total': tasks.length,
      'done': tasks.where((t) => t.isDone).length,
    };
  }

  // ─── Delete ALL tasks for current user (used in reset) ────────────────────
  static Future<void> deleteAllForCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final prefix = '${_prefix}${_uid}_';
    final keys = prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
    for (final k in keys) {
      await prefs.remove(k);
    }
  }
}

class DateTimeHelper {
  static int daysInMonth(int year, int month) =>
      DateTime(year, month + 1, 0).day;
}