import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';

class TasbihStorageService {
  static const String _keyCurrentCount = 'tasbih_current_count';
  static const String _keyTargetCount = 'tasbih_target_count';
  static const String _keySelectedPresetId = 'tasbih_selected_preset_id';
  static const String _keyCustomPresets = 'tasbih_custom_presets';
  static const String _keyDailyStatsPrefix = 'tasbih_daily_';
  static const String _keyTotalLifetimeCount = 'tasbih_total_lifetime_count';

  static const List<TasbihPreset> defaultPresets = [
    TasbihPreset(
      id: 'subhanallah',
      arabicText: 'سُبْحَانَ اللَّهِ',
      transliteration: 'SubhanAllah',
      defaultTarget: 33,
    ),
    TasbihPreset(
      id: 'alhamdulillah',
      arabicText: 'الْحَمْدُ لِلَّهِ',
      transliteration: 'Alhamdulillah',
      defaultTarget: 33,
    ),
    TasbihPreset(
      id: 'allahuakbar',
      arabicText: 'اللَّهُ أَكْبَرُ',
      transliteration: 'Allahu Akbar',
      defaultTarget: 34,
    ),
    TasbihPreset(
      id: 'lailahaillallah',
      arabicText: 'لَا إِلَهَ إِلَّا اللَّهُ',
      transliteration: 'La ilaha illallah',
      defaultTarget: 100,
    ),
    TasbihPreset(
      id: 'astaghfirullah',
      arabicText: 'أَسْتَغْفِرُ اللَّهَ',
      transliteration: 'Astaghfirullah',
      defaultTarget: 100,
    ),
    TasbihPreset(
      id: 'salawat',
      arabicText: 'اللَّهُمَّ صَلِّ عَلَى مُحَمَّدٍ',
      transliteration: 'Allahumma Salli Ala Muhammad',
      defaultTarget: 100,
    ),
  ];

  // ── SAVE SESSION STATE ──────────────────────────────────────────────────
  static Future<void> saveCurrentSession({
    required int count,
    required int target,
    required String presetId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyCurrentCount, count);
    await prefs.setInt(_keyTargetCount, target);
    await prefs.setString(_keySelectedPresetId, presetId);
  }

  // ── LOAD SESSION STATE ──────────────────────────────────────────────────
  static Future<Map<String, dynamic>> loadCurrentSession() async {
    final prefs = await SharedPreferences.getInstance();
    final count = prefs.getInt(_keyCurrentCount) ?? 0;
    final target = prefs.getInt(_keyTargetCount) ?? 33;
    final presetId = prefs.getString(_keySelectedPresetId) ?? 'subhanallah';

    return {
      'count': count,
      'target': target,
      'presetId': presetId,
    };
  }

  // ── RECORD INCREMENT IN DAILY STATS ────────────────────────────────────
  static Future<void> recordCountIncrement({int amount = 1}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final dateKey = '$_keyDailyStatsPrefix${now.year}_${now.month}_${now.day}';

      final currentDaily = prefs.getInt(dateKey) ?? 0;
      await prefs.setInt(dateKey, currentDaily + amount);

      final totalLifetime = prefs.getInt(_keyTotalLifetimeCount) ?? 0;
      await prefs.setInt(_keyTotalLifetimeCount, totalLifetime + amount);
    } catch (e) {
      debugPrint('Error recording Tasbih count increment: $e');
    }
  }

  // ── GET DAILY COUNT ─────────────────────────────────────────────────────
  static Future<int> getTodayCount() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final dateKey = '$_keyDailyStatsPrefix${now.year}_${now.month}_${now.day}';
    return prefs.getInt(dateKey) ?? 0;
  }

  // ── GET LIFETIME TOTAL COUNT ────────────────────────────────────────────
  static Future<int> getLifetimeCount() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_keyTotalLifetimeCount) ?? 0;
  }

  // ── CUSTOM PRESETS MANAGEMENT ───────────────────────────────────────────
  static Future<List<TasbihPreset>> loadAllPresets() async {
    final prefs = await SharedPreferences.getInstance();
    final rawCustom = prefs.getStringList(_keyCustomPresets) ?? [];

    final List<TasbihPreset> customPresets = rawCustom.map((item) {
      final map = jsonDecode(item) as Map<String, dynamic>;
      return TasbihPreset.fromMap(map);
    }).toList();

    return [...defaultPresets, ...customPresets];
  }

  static Future<void> addCustomPreset(TasbihPreset preset) async {
    final prefs = await SharedPreferences.getInstance();
    final rawCustom = prefs.getStringList(_keyCustomPresets) ?? [];

    rawCustom.add(jsonEncode(preset.toMap()));
    await prefs.setStringList(_keyCustomPresets, rawCustom);
  }

  static Future<void> deleteCustomPreset(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final rawCustom = prefs.getStringList(_keyCustomPresets) ?? [];

    rawCustom.removeWhere((item) {
      final map = jsonDecode(item) as Map<String, dynamic>;
      return map['id'] == id;
    });

    await prefs.setStringList(_keyCustomPresets, rawCustom);
  }
}
