class HijriDateService {
  static const List<String> _hijriMonthsArabic = [
    'محرم',
    'صفر',
    'ربيع الأول',
    'ربيع الثاني',
    'جمادى الأولى',
    'جمادى الآخرة',
    'رجب',
    'شعبان',
    'رمضان',
    'شوال',
    'ذو القعدة',
    'ذو الحجة',
  ];

  static const List<String> _arabicDays = [
    'الأحد',
    'الإثنين',
    'الثلاثاء',
    'الأربعاء',
    'الخميس',
    'الجمعة',
    'السبت',
  ];

  /// Returns calculated Hijri Date String: e.g. "الإثنين، 14 رمضان 1446 هـ"
  static String getTodayHijriFormatted([DateTime? date]) {
    final d = date ?? DateTime.now();
    final hijri = _gregorianToHijri(d);

    final dayName = _arabicDays[d.weekday % 7];
    final monthName = _hijriMonthsArabic[hijri['month']! - 1];

    return '$dayName، ${hijri['day']} $monthName ${hijri['year']} هـ';
  }

  /// Convert Gregorian DateTime to Hijri (Kuwaiti algorithm approximation)
  static Map<String, int> _gregorianToHijri(DateTime date) {
    int day = date.day;
    int month = date.month;
    int year = date.year;

    if (month < 3) {
      year -= 1;
      month += 12;
    }

    final a = (year / 100).floor();
    final b = 2 - a + (a / 4).floor();
    final julianDay =
        (365.25 * (year + 4716)).floor() + (30.6001 * (month + 1)).floor() + day + b - 1524.5;

    final z = julianDay - 1948439.5;
    final cyc = (z / 10631).floor();
    final z2 = z - cyc * 10631;

    final iy = (z2 / 354.366).floor();
    final z3 = z2 - (iy * 354.366).floor();

    int hMonth = ((z3 + 1.0) / 29.5).floor() + 1;
    if (hMonth > 12) hMonth = 12;

    int hDay = (z3 - ((hMonth - 1) * 29.5)).floor() + 1;
    int hYear = cyc * 30 + iy + 1;

    return {
      'day': hDay.clamp(1, 30),
      'month': hMonth.clamp(1, 12),
      'year': hYear,
    };
  }

  /// Dynamic Islamic Time-of-Day Greeting
  static String getDynamicIslamicGreeting([DateTime? time]) {
    final hour = (time ?? DateTime.now()).hour;
    if (hour >= 4 && hour < 12) {
      return 'صباح الخير والبركة والعافية 🌅';
    } else if (hour >= 12 && hour < 17) {
      return 'مساء النور والسرور والقبول ☀️';
    } else if (hour >= 17 && hour < 22) {
      return 'مساء الخير والطمأنينة والسكينة 🌇';
    } else {
      return 'طاب مساؤك وجمّل الله ليلتك بالذكر 🌙';
    }
  }

  /// Known Islamic Events list
  static const List<Map<String, String>> islamicEvents = [
    {
      'date': '1 محرم',
      'title': 'رأس السنة الهجرية',
      'description': 'بداية العام الهجري الجديد وذكرى هجرة النبي ﷺ إلى المدينة.',
    },
    {
      'date': '10 محرم',
      'title': 'يوم عاشوراء',
      'description': 'اليوم الذي نجا الله فيه موسى عليه السلام، ويُستحب صيامه.',
    },
    {
      'date': '12 ربيع الأول',
      'title': 'المولد النبوي الشريف',
      'description': 'ذكرى مولد سيد الخلق ونبي الهدى محمد ﷺ.',
    },
    {
      'date': '27 رجب',
      'title': 'ذكري الإسراء والمعراج',
      'description': 'معجزة الإسراء بالنبي ﷺ من المسجد الحرام إلى المسجد الأقصى.',
    },
    {
      'date': '1 رمضان',
      'title': 'بداية شهر رمضان المبارك',
      'description': 'شهر الصيام والقيام وتلاوة القرآن العظيم.',
    },
    {
      'date': '1 شوال',
      'title': 'عيد الفطر المبارك',
      'description': 'عيد المسلمين وفرحة الصائمين بتمام شهر رمضان.',
    },
    {
      'date': '9 ذو الحجة',
      'title': 'يوم عرفة المبارك',
      'description': 'أعظم أيام السنة وأفضل أيام الدعاء وصيامه يكفر سنتين.',
    },
    {
      'date': '10 ذو الحجة',
      'title': 'عيد الأضحى المبارك',
      'description': 'عيد النحر الأكبر وذكرى التضحية والفداء والتقرب إلى الله.',
    },
  ];
}
