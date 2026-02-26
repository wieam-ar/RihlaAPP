import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:rihla_app/data/models/surahmodel.dart';

class QuranService {
  static const String _baseUrl = 'https://api.alquran.cloud/v1';

  // ================= FETCH ALL SURAHS =================
  static Future<List<Surah>> fetchSurahs() async {
    final response = await http.get(Uri.parse('$_baseUrl/surah'));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final List list = data['data'];
      return list.map((e) => Surah.fromJson(e)).toList();
    }

    throw Exception('Failed to load surahs');
  }

  // ================= FETCH SURAH AYAT =================
  static Future<List<dynamic>> fetchSurahAyahs(int surahNumber) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/surah/$surahNumber/ar.alafasy'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data']['ayahs'];
    }

    throw Exception('Failed to load ayahs');
  }

  // ================= FETCH JUZ =================
  static Future<List<dynamic>> fetchJuz(int juzNumber) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/juz/$juzNumber/ar.alafasy'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data']['ayahs'];
    }

    throw Exception('Failed to load juz');
  }
}