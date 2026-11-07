/// Representation of a Quran Reciter (قارئ القرآن)
class ReciterModel {
  final String id;
  final String nameArabic;
  final String nameEnglish;
  final String rewayah; // e.g. حفص عن عاصم
  final String audioBaseUrl; // Base URL pattern for MP3 Quran streams
  final String? photoUrl;
  final bool isPopular;

  const ReciterModel({
    required this.id,
    required this.nameArabic,
    required this.nameEnglish,
    required this.rewayah,
    required this.audioBaseUrl,
    this.photoUrl,
    this.isPopular = false,
  });

  /// Generate complete MP3 URL for a specific Surah number (1 - 114)
  String getSurahAudioUrl(int surahNumber) {
    final paddedNumber = surahNumber.toString().padLeft(3, '0');
    if (audioBaseUrl.endsWith('/')) {
      return '$audioBaseUrl$paddedNumber.mp3';
    }
    return '$audioBaseUrl/$paddedNumber.mp3';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nameArabic': nameArabic,
      'nameEnglish': nameEnglish,
      'rewayah': rewayah,
      'audioBaseUrl': audioBaseUrl,
      'photoUrl': photoUrl,
      'isPopular': isPopular,
    };
  }

  factory ReciterModel.fromMap(Map<String, dynamic> map) {
    return ReciterModel(
      id: map['id'] ?? '',
      nameArabic: map['nameArabic'] ?? '',
      nameEnglish: map['nameEnglish'] ?? '',
      rewayah: map['rewayah'] ?? 'حفص عن عاصم',
      audioBaseUrl: map['audioBaseUrl'] ?? '',
      photoUrl: map['photoUrl'],
      isPopular: map['isPopular'] ?? false,
    );
  }
}
