import 'package:shared_preferences/shared_preferences.dart';

class QuranBookmarksService {
  static const String _keyFavoriteDhikrs = 'islamic_fav_dhikrs';
  static const String _keyFavoriteReciters = 'islamic_fav_reciters';
  static const String _keyLastReadSurah = 'quran_last_read_surah_num';
  static const String _keyLastReadAyah = 'quran_last_read_ayah_num';
  static const String _keyScrollOffsetPrefix = 'quran_scroll_offset_';
  static const String _keyAutoScrollSpeed = 'quran_autoscroll_speed';

  // ── FAVORITE DHIKRS ─────────────────────────────────────────────────────
  static Future<List<String>> getFavoriteDhikrIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyFavoriteDhikrs) ?? [];
  }

  static Future<bool> isDhikrFavorite(String dhikrId) async {
    final list = await getFavoriteDhikrIds();
    return list.contains(dhikrId);
  }

  static Future<void> toggleFavoriteDhikr(String dhikrId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyFavoriteDhikrs) ?? [];
    if (list.contains(dhikrId)) {
      list.remove(dhikrId);
    } else {
      list.add(dhikrId);
    }
    await prefs.setStringList(_keyFavoriteDhikrs, list);
  }

  // ── BOOKMARKED SURAHS & AYAHS ───────────────────────────────────────────
  static Future<void> saveLastReadPosition({
    required int surahNumber,
    required String surahName,
    int ayahNumber = 1,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyLastReadSurah, surahNumber);
    await prefs.setInt(_keyLastReadAyah, ayahNumber);
    await prefs.setString('quran_last_read_surah_name', surahName);
  }

  static Future<Map<String, dynamic>> getLastReadPosition() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'surahNumber': prefs.getInt(_keyLastReadSurah) ?? 1,
      'ayahNumber': prefs.getInt(_keyLastReadAyah) ?? 1,
      'surahName': prefs.getString('quran_last_read_surah_name') ?? 'الفاتحة',
    };
  }

  // ── SURAH SCROLL OFFSET PROGRESS (Task 3) ──────────────────────────────
  static Future<void> saveSurahScrollOffset(int surahNumber, double offset) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('$_keyScrollOffsetPrefix$surahNumber', offset);
  }

  static Future<double> getSurahScrollOffset(int surahNumber) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble('$_keyScrollOffsetPrefix$surahNumber') ?? 0.0;
  }

  // ── AUTO-SCROLL SPEED SETTING (Task 9) ──────────────────────────────────
  static Future<void> saveAutoScrollSpeed(double speed) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_keyAutoScrollSpeed, speed);
  }

  static Future<double> getAutoScrollSpeed() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getDouble(_keyAutoScrollSpeed) ?? 1.0;
  }

  // ── FAVORITE RECITERS ───────────────────────────────────────────────────
  static Future<List<String>> getFavoriteReciterIds() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_keyFavoriteReciters) ?? ['alafasy', 'sudais'];
  }

  static Future<void> toggleFavoriteReciter(String reciterId) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyFavoriteReciters) ?? ['alafasy', 'sudais'];
    if (list.contains(reciterId)) {
      list.remove(reciterId);
    } else {
      list.add(reciterId);
    }
    await prefs.setStringList(_keyFavoriteReciters, list);
  }
}
