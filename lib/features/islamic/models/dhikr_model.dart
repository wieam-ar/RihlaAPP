import 'dart:convert';

/// Representation of a single Dhikr (Supplication / Remembrance)
class DhikrItem {
  final String id;
  final String arabicText;
  final String categoryId;
  final String reference; // Authentic source (e.g., البخاري، مسلم، القرآن الكريم)
  final int count; // Recommended repetitions count
  final String translation; // Translation / explanation in English or secondary language
  final String benefit; // Authentic virtue / benefit (فضل الذكر)
  final String? audioUrl; // Optional pronunciation audio
  bool isFavorite;
  int currentCount; // User's interactive session progress

  DhikrItem({
    required this.id,
    required this.arabicText,
    required this.categoryId,
    required this.reference,
    required this.count,
    required this.translation,
    required this.benefit,
    this.audioUrl,
    this.isFavorite = false,
    this.currentCount = 0,
  });

  bool get isCompleted => currentCount >= count;

  DhikrItem copyWith({
    String? id,
    String? arabicText,
    String? categoryId,
    String? reference,
    int? count,
    String? translation,
    String? benefit,
    String? audioUrl,
    bool? isFavorite,
    int? currentCount,
  }) {
    return DhikrItem(
      id: id ?? this.id,
      arabicText: arabicText ?? this.arabicText,
      categoryId: categoryId ?? this.categoryId,
      reference: reference ?? this.reference,
      count: count ?? this.count,
      translation: translation ?? this.translation,
      benefit: benefit ?? this.benefit,
      audioUrl: audioUrl ?? this.audioUrl,
      isFavorite: isFavorite ?? this.isFavorite,
      currentCount: currentCount ?? this.currentCount,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'arabicText': arabicText,
      'categoryId': categoryId,
      'reference': reference,
      'count': count,
      'translation': translation,
      'benefit': benefit,
      'audioUrl': audioUrl,
      'isFavorite': isFavorite,
      'currentCount': currentCount,
    };
  }

  factory DhikrItem.fromMap(Map<String, dynamic> map) {
    return DhikrItem(
      id: map['id'] ?? '',
      arabicText: map['arabicText'] ?? '',
      categoryId: map['categoryId'] ?? '',
      reference: map['reference'] ?? '',
      count: map['count'] ?? 1,
      translation: map['translation'] ?? '',
      benefit: map['benefit'] ?? '',
      audioUrl: map['audioUrl'],
      isFavorite: map['isFavorite'] ?? false,
      currentCount: map['currentCount'] ?? 0,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory DhikrItem.fromJson(String source) =>
      DhikrItem.fromMap(jsonDecode(source));
}

/// Category of Adhkar
class DhikrCategory {
  final String id;
  final String titleArabic;
  final String titleEnglish;
  final String iconName;
  final String description;
  final int totalItems;

  const DhikrCategory({
    required this.id,
    required this.titleArabic,
    required this.titleEnglish,
    required this.iconName,
    required this.description,
    required this.totalItems,
  });
}

/// Electronic Tasbih Preset or Custom Dhikr Item
class TasbihPreset {
  final String id;
  final String arabicText;
  final String transliteration;
  final int defaultTarget;
  final bool isCustom;

  const TasbihPreset({
    required this.id,
    required this.arabicText,
    required this.transliteration,
    this.defaultTarget = 33,
    this.isCustom = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'arabicText': arabicText,
      'transliteration': transliteration,
      'defaultTarget': defaultTarget,
      'isCustom': isCustom,
    };
  }

  factory TasbihPreset.fromMap(Map<String, dynamic> map) {
    return TasbihPreset(
      id: map['id'] ?? '',
      arabicText: map['arabicText'] ?? '',
      transliteration: map['transliteration'] ?? '',
      defaultTarget: map['defaultTarget'] ?? 33,
      isCustom: map['isCustom'] ?? false,
    );
  }
}
