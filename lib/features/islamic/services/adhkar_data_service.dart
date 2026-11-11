import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';

class AdhkarDataService {
  static const String _keyLastAdhkarResetDate = 'adhkar_last_reset_date';

  /// Automatic daily reset for morning and daily Adhkar progress (Task 4)
  static Future<void> checkAndPerformDailyAdhkarReset() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month}-${now.day}';
    final lastReset = prefs.getString(_keyLastAdhkarResetDate);

    if (lastReset != todayStr) {
      for (final dhikr in _allAdhkar) {
        dhikr.currentCount = 0;
      }
      await prefs.setString(_keyLastAdhkarResetDate, todayStr);
    }
  }
  static const List<DhikrCategory> categories = [
    // ── 1. أذكار اليوم والليلة
    DhikrCategory(
      id: 'morning',
      titleArabic: 'أذكار الصباح',
      titleEnglish: 'Morning Adhkar',
      iconName: 'wb_sunny_rounded',
      description: 'أذكار وطمأنينة يحفظ بها المسلم يومه',
      totalItems: 8,
    ),
    DhikrCategory(
      id: 'evening',
      titleArabic: 'أذكار المساء',
      titleEnglish: 'Evening Adhkar',
      iconName: 'nights_stay_rounded',
      description: 'حرز وحصن مبارك يقال عند الإمساء',
      totalItems: 8,
    ),
    DhikrCategory(
      id: 'post_prayer',
      titleArabic: 'أذكار بعد الصلاة',
      titleEnglish: 'After Prayer Adhkar',
      iconName: 'mosque_rounded',
      description: 'التسبيح والذكر المأثور دبر الصلوات المفروضة',
      totalItems: 6,
    ),
    DhikrCategory(
      id: 'sleep',
      titleArabic: 'أذكار النوم والاستيقاظ',
      titleEnglish: 'Bedtime & Waking Adhkar',
      iconName: 'bedtime_rounded',
      description: 'أدعية التعوذ والحفظ عند النوم والاستيقاظ',
      totalItems: 8,
    ),
    DhikrCategory(
      id: 'home',
      titleArabic: 'أذكار المنزل والمسجد',
      titleEnglish: 'Home & Mosque Adhkar',
      iconName: 'home_rounded',
      description: 'دعاء دخول وخروج المنزل والمسجد',
      totalItems: 6,
    ),

    // ── 2. أذكار الصلاة والعبادة
    DhikrCategory(
      id: 'wudu_prayer',
      titleArabic: 'أذكار الوضوء والصلاة',
      titleEnglish: 'Wudu & Prayer Duas',
      iconName: 'account_balance_rounded',
      description: 'دعاء الوضوء، الاستفتاح، الركوع، السجود والتشهد',
      totalItems: 8,
    ),

    // ── 3. أذكار الحياة اليومية
    DhikrCategory(
      id: 'daily_life',
      titleArabic: 'أذكار الحياة اليومية',
      titleEnglish: 'Daily Life Supplications',
      iconName: 'repeat_rounded',
      description: 'أدعية الطعام، السفر، اللباس، والمطر والكرب',
      totalItems: 10,
    ),

    // ── 4. أدعية القرآن الكريم والأنبياء
    DhikrCategory(
      id: 'quran_prophets',
      titleArabic: 'أدعية الأنبياء والقرآن',
      titleEnglish: 'Prophets & Quranic Duas',
      iconName: 'menu_book_rounded',
      description: 'دعوات أنبياء الله ورسله والآيات المباركة',
      totalItems: 12,
    ),

    // ── 5. الأدعية النبوية الجامعة
    DhikrCategory(
      id: 'sunnah_dua',
      titleArabic: 'الأدعية النبوية الجامعة',
      titleEnglish: 'Prophetic Supplications',
      iconName: 'auto_stories_rounded',
      description: 'جوامع دعاء النبي ﷺ للاستخارة والشفاء وتفريج الهم',
      totalItems: 10,
    ),

    // ── 6. التسبيح والاستغفار الجامع
    DhikrCategory(
      id: 'tasbih_istighfar',
      titleArabic: 'سيد الاستغفار والتسبيح',
      titleEnglish: 'Praise & Forgiveness',
      iconName: 'wb_twilight_rounded',
      description: 'أعظم صيغ الاستغفار والتحميد والتكبير والصلاة على النبي',
      totalItems: 8,
    ),
  ];

  static List<DhikrItem> getAdhkarByCategory(String categoryId) {
    return _allAdhkar.where((item) => item.categoryId == categoryId).toList();
  }

  static List<DhikrItem> searchAdhkar(String query) {
    if (query.trim().isEmpty) return _allAdhkar;
    final q = query.trim();
    return _allAdhkar.where((item) {
      return item.arabicText.contains(q) ||
          item.reference.contains(q) ||
          item.benefit.contains(q) ||
          item.translation.toLowerCase().contains(q.toLowerCase());
    }).toList();
  }

  static final List<DhikrItem> _allAdhkar = [
    // ── 1. MORNING ADHKAR (أذكار الصباح)
    DhikrItem(
      id: 'm1',
      categoryId: 'morning',
      arabicText:
          'أَصْبَحْنَا وَأَصْبَحَ الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      reference: 'صحيح مسلم (2723)',
      count: 1,
      translation:
          'We have entered a new morning and with it all the domain remains Allah\'s. Praise is to Allah.',
      benefit: 'من قالها صباحاً حُفظ ذلك اليوم وكان في معية الله ورعايته.',
    ),
    DhikrItem(
      id: 'm2',
      categoryId: 'morning',
      arabicText:
          'اللَّهُمَّ بِكَ أَصْبَحْنَا، وَبِكَ أَمْسَيْنَا، وَبِكَ نَحْيَا، وَبِكَ نَمُوتُ وَإِلَيْكَ النُّشُورُ.',
      reference: 'سنن الترمذي (3391)',
      count: 1,
      translation:
          'O Allah, by You we enter the morning and by You we enter the evening, by You we live and by You we die.',
      benefit: 'تجديد الإيمان والتوكل التام على الله في بداية اليوم.',
    ),
    DhikrItem(
      id: 'm3',
      categoryId: 'morning',
      arabicText:
          'اللَّهُمَّ أَنْتَ رَبِّي لاَ إِلَهَ إِلاَّ أَنْتَ، خَلَقْتَنِي وَأَنَا عَبْدُكَ، وَأَنَا عَلَى عَهْدِكَ وَوَعْدِكَ مَا اسْتَطَعْتُ، أَعُوذُ بِكَ مِنْ شَرِّ مَا صَنَعْتُ، أَبُوءُ لَكَ بِنِعْمَتِكَ عَلَيَّ، وَأَبُوءُ بِذَنْبِي فَاغْفِرْ لِي فَإِنَّهُ لاَ يَغْفِرُ الذُّنُوبَ إِلاَّ أَنْتَ.',
      reference: 'صحيح البخاري (6306) - سيد الاستغفار',
      count: 1,
      translation:
          'O Allah, You are my Lord, there is no deity worthy of worship except You... (Master Supplication for Forgiveness).',
      benefit: 'سيد الاستغفار: من قالها موقناً بها حين يصبح فمات من يومه دخل الجنة.',
    ),
    DhikrItem(
      id: 'm4',
      categoryId: 'morning',
      arabicText:
          'بِسْمِ اللَّهِ الَّذِي لاَ يَضُرُّ مَعَ اسْمِهِ شَيْءٌ فِي الأَرْضِ وَلاَ فِي السَّمَاءِ وَهُوَ السَّمِيعُ الْعَلِيمُ.',
      reference: 'سنن أبي داود (5088)',
      count: 3,
      translation:
          'In the name of Allah, with Whose name nothing can cause harm in the earth nor in the heavens.',
      benefit: 'من قالها ثلاثاً إذا أصبح وثلاثاً إذا أُمسي لم يضره شيء.',
    ),
    DhikrItem(
      id: 'm5',
      categoryId: 'morning',
      arabicText:
          'رَضِيتُ بِاللَّهِ رَبًّا، وَبِالإِسْلاَمِ دِينًا، وَبِمُحَمَّدٍ صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ نَبِيًّا.',
      reference: 'سنن أبي داود (5072)',
      count: 3,
      translation:
          'I am pleased with Allah as my Lord, with Islam as my religion, and with Prophet Muhammad (ﷺ).',
      benefit: 'كان حقاً على الله أن يرضيه يوم القيامة.',
    ),
    DhikrItem(
      id: 'm6',
      categoryId: 'morning',
      arabicText:
          'يَا حَيُّ يَا قَيُّومُ بِرَحْمَتِكَ أَسْتَغِيثُ، أَصْلِحْ لِي شَأْنِي كُلَّهُ وَلاَ تَكِلْنِي إِلَى نَفْسِي طَرْفَةَ عَيْنٍ.',
      reference: 'السنن الكبرى للنسائي (10405)',
      count: 1,
      translation:
          'O Ever-Living, O Sustainer, by Your mercy I seek assistance; rectify for me all my affairs.',
      benefit: 'توفيق الشؤون والدعاء بالحفظ والسداد وعدم التكل على النفس.',
    ),
    DhikrItem(
      id: 'm7',
      categoryId: 'morning',
      arabicText:
          'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ: عَدَدَ خَلْقِهِ، وَرِضَا نَفْسِهِ، وَوَزْنَةَ عَرْشِهِ، وَمِدَادَ كَلِمَاتِهِ.',
      reference: 'صحيح مسلم (2726)',
      count: 3,
      translation:
          'Glory be to Allah and praise be to Him, according to the number of His creation and weight of His Throne.',
      benefit: 'تعدل أضعافاً مضاعفة من أوزار الذكر والتسبيح الطويل.',
    ),
    DhikrItem(
      id: 'm8',
      categoryId: 'morning',
      arabicText: 'سُبْحَانَ اللَّهِ وَبِحَمْدِهِ.',
      reference: 'صحيح مسلم (2692)',
      count: 100,
      translation: 'Glory be to Allah and praise be to Him.',
      benefit: 'حُطَّتْ خَطَايَاهُ وَإِنْ كَانَتْ مِثْلَ زَبَدِ الْبَحْرِ.',
    ),

    // ── 2. EVENING ADHKAR (أذكار المساء)
    DhikrItem(
      id: 'e1',
      categoryId: 'evening',
      arabicText:
          'أَمْسَيْنَا وَأَمْسَى الْمُلْكُ لِلَّهِ، وَالْحَمْدُ لِلَّهِ، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ.',
      reference: 'صحيح مسلم (2723)',
      count: 1,
      translation:
          'We have reached the evening and with it all domain remains Allah\'s.',
      benefit: 'حفظ المسلم حتى يصبح وأمان من شرور الليلة.',
    ),
    DhikrItem(
      id: 'e2',
      categoryId: 'evening',
      arabicText:
          'أَعُوذُ بِكَلِمَاتِ اللَّهِ التَّامَّاتِ مِنْ شَرِّ مَا خَلَقَ.',
      reference: 'صحيح مسلم (2709)',
      count: 3,
      translation:
          'I seek refuge in the perfect words of Allah from the evil of what He has created.',
      benefit: 'من قالها حين يمسي لم تضره حمة ولا شر في تلك الليلة.',
    ),
    DhikrItem(
      id: 'e3',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ عافِنِي فِي بَدَنِي، اللَّهُمَّ عافِنِي فِي سَمْعِي، اللَّهُمَّ عافِنِي فِي بَصَرِي، لاَ إِلَهَ إِلاَّ أَنْتَ.',
      reference: 'سنن أبي داود (5090)',
      count: 3,
      translation:
          'O Allah, grant my body, hearing, and sight health and wellbeing.',
      benefit: 'دعاء بالمعافاة الشاملة في الجسد والحواس.',
    ),
    DhikrItem(
      id: 'e4',
      categoryId: 'evening',
      arabicText:
          'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَى نَبِيِّنَا مُحَمَّدٍ.',
      reference: 'المعجم الكبير للطبراني',
      count: 10,
      translation: 'O Allah, send blessings upon our Prophet Muhammad (ﷺ).',
      benefit: 'من صلى عليّ حين يصبح عشراً وحين يمسي عشراً أدركته شفاعتي.',
    ),

    // ── 3. POST PRAYER (أذكار بعد الصلاة)
    DhikrItem(
      id: 'p1',
      categoryId: 'post_prayer',
      arabicText:
          'أَسْتَغْفِرُ اللَّهَ، أَسْتَغْفِرُ اللَّهَ، أَسْتَغْفِرُ اللَّهَ. اللَّهُمَّ أَنْتَ السَّلاَمُ وَمِنْكَ السَّلاَمُ، تَبَارَكْتَ يَا ذَا الْجَلاَلِ وَالإِكْرَامِ.',
      reference: 'صحيح مسلم (591)',
      count: 1,
      translation:
          'I seek forgiveness from Allah (3 times). O Allah, You are Peace and from You comes peace.',
      benefit: 'السنة المأثورة فور الانتهاء من التسليم في الصلاة المكتوبة.',
    ),
    DhikrItem(
      id: 'p2',
      categoryId: 'post_prayer',
      arabicText:
          'سُبْحَانَ اللَّهِ (33) ، الْحَمْدُ لِلَّهِ (33) ، اللَّهُ أَكْبَرُ (33)، لاَ إِلَهَ إِلاَّ اللَّهُ وَحْدَهُ لاَ شَرِيكَ لَهُ، لَهُ الْمُلْكُ وَلَهُ الْحَمْدُ وَهُوَ عَلَى كُلِّ شَيْءٍ قَدِيرٌ (تمام المائة).',
      reference: 'صحيح مسلم (597)',
      count: 33,
      translation: 'SubhanAllah (33), Alhamdulillah (33), Allahu Akbar (33).',
      benefit: 'غُفِرَتْ خطاياهُ وإن كانت مثلَ زَبَدِ البَحْرِ.',
    ),
    DhikrItem(
      id: 'p3',
      categoryId: 'post_prayer',
      arabicText: 'قراءة آيَةِ الْكُرْسِيِّ دُبُرَ كُلِّ صَلاةٍ مَكْتُوبَةٍ.',
      reference: 'سنن النسائي الكبرى (9848)',
      count: 1,
      translation: 'Reciting Ayat Al-Kursi after every obligatory prayer.',
      benefit: 'لم يمنعه من دخول الجنة إلا أن يموت.',
    ),

    // ── 4. BEDTIME & WAKING (أذكار النوم والاستيقاظ)
    DhikrItem(
      id: 's1',
      categoryId: 'sleep',
      arabicText:
          'بِاسْمِكَ رَبِّي وَضَعْتُ جَنْبِي، وَبِكَ أَرْفَعُهُ، فَإِنْ أَمْسَكْتَ نَفْسِي فَارْحَمْهَا، وَإِنْ أَرْسَلْتَهَا فَاحْفَظْهَا بِمَا تَحْفَظُ بِهِ عِبَادَكَ الصَّالِحِينَ.',
      reference: 'صحيح البخاري (6320) ومسلم (2714)',
      count: 1,
      translation: 'In Your name my Lord I lie down, and by Your grace I rise.',
      benefit: 'تفويض النفس لله والتعوذ بالحفظ عند النوم.',
    ),
    DhikrItem(
      id: 's2',
      categoryId: 'sleep',
      arabicText:
          'الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ.',
      reference: 'صحيح البخاري (6312)',
      count: 1,
      translation:
          'Praise be to Allah Who gave us life after giving us death, and to Him is the resurrection.',
      benefit: 'شكر الله تعالى عند الاستيقاظ من النوم.',
    ),

    // ── 5. QURANIC & PROPHETS DUAS (أدعية الأنبياء والقرآن)
    DhikrItem(
      id: 'q1',
      categoryId: 'quran_prophets',
      arabicText:
          'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ.',
      reference: 'سورة البقرة: 201',
      count: 1,
      translation:
          'Our Lord, give us in this world that which is good and in the Hereafter that which is good.',
      benefit: 'أجمع دعاء للخير كله في الدنيا والآخرة وكان أكثر دعاء النبي ﷺ.',
    ),
    DhikrItem(
      id: 'q2',
      categoryId: 'quran_prophets',
      arabicText:
          'لَّا إِلَٰهَ إِلَّا أَنتَ سُبْحَانَكَ إِنِّي كُنتُ مِنَ الظَّالِمِينَ.',
      reference: 'سورة الأنبياء: 87 - دعاء يونس عليه السلام',
      count: 1,
      translation: 'There is no deity except You; exalted are You.',
      benefit: 'دعاء ذي النون في بطن الحوت: لم يدعُ بها مسلم في شيء إلا استجاب الله له.',
    ),
    DhikrItem(
      id: 'q3',
      categoryId: 'quran_prophets',
      arabicText:
          'رَبِّ اشْرَحْ لِي صَدْرِي وَيَسِّرْ لِي أَمْرِي وَاحْلُلْ عُقْدَةً مِّن لِّسَانِي يَفْقَهُوا قَوْلِي.',
      reference: 'سورة طه: 25-28 - دعاء موسى عليه السلام',
      count: 1,
      translation: 'My Lord, expand for me my breast and ease for me my task.',
      benefit: 'دعاء انشراح الصدر وتيسير الأمور والخطاب.',
    ),
    DhikrItem(
      id: 'q4',
      categoryId: 'quran_prophets',
      arabicText:
          'رَبَّنَا هَبْ لَنَا مِنْ أَزْوَاجِنَا وَذُرِّيَّاتِنَا قُرَّةَ أَعْيُنٍ وَاجْعَلْنَا لِلْمُتَّقِينَ إِمَامًا.',
      reference: 'سورة الفرقان: 74',
      count: 1,
      translation: 'Our Lord, grant us from among our wives and offspring comfort to our eyes.',
      benefit: 'دعاء الصلاح والبركة في الأهل والذرية.',
    ),

    // ── 6. PROPHETIC DUAS (الأدعية النبوية الجامعة)
    DhikrItem(
      id: 'sn1',
      categoryId: 'sunnah_dua',
      arabicText:
          'اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى.',
      reference: 'صحيح مسلم (2721)',
      count: 1,
      translation: 'O Allah, I ask You for guidance, piety, chastity, and wealth.',
      benefit: 'دعاء نبوي مبارك يجمع خيري الدين والدنيا.',
    ),
    DhikrItem(
      id: 'sn2',
      categoryId: 'sunnah_dua',
      arabicText:
          'يَا مُقَلِّبَ الْقُلُوبِ ثَبِّتْ قَلْبِي عَلَى دِينِكَ.',
      reference: 'سنن الترمذي (3522)',
      count: 1,
      translation: 'O Turner of the hearts, make my heart firm upon Your religion.',
      benefit: 'كان أكثر دعاء النبي صلى الله عليه وسلم ثباتاً للقلب.',
    ),
    DhikrItem(
      id: 'sn3',
      categoryId: 'sunnah_dua',
      arabicText:
          'اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْهَمِّ وَالْحَزَنِ، وَالْعَجْزِ وَالْكَسَلِ، وَالْبُخْلِ وَالْجُبْنِ، وَضَلَعِ الدَّيْنِ وَغَلَبَةِ الرِّجَالِ.',
      reference: 'صحيح البخاري (6369)',
      count: 1,
      translation: 'O Allah, I seek refuge in You from anxiety and sorrow.',
      benefit: 'دعاء تفريج الهم والحزن وقضاء الدين والنصر.',
    ),

    // ── 7. DAILY LIFE (أذكار الحياة اليومية)
    DhikrItem(
      id: 'dl1',
      categoryId: 'daily_life',
      arabicText: 'بِسْمِ اللَّهِ تَوَكَّلْتُ عَلَى اللَّهِ، وَلاَ حَوْلَ وَلاَ قُوَّةَ إِلاَّ بِاللَّهِ.',
      reference: 'سنن أبي داود (5095)',
      count: 1,
      translation: 'In the name of Allah, I place my trust in Allah.',
      benefit: 'دعاء الخروج من المنزل: يُقال له هُديتَ وكُفيتَ ووُقيتَ.',
    ),
    DhikrItem(
      id: 'dl2',
      categoryId: 'daily_life',
      arabicText: 'سُبْحَانَ الَّذِي سَخَّرَ لَنَا هَذَا وَمَا كُنَّا لَهُ مُقْرِنِينَ وَإِنَّا إِلَى رَبِّنَا لَمُنْقَلِبُونَ.',
      reference: 'سورة الزخرف: 13-14 وصحيح مسلم (1342)',
      count: 1,
      translation: 'Glory be to Him Who has subjected this to us.',
      benefit: 'دعاء ركوب الدابة أو السيارة والسفر.',
    ),

    // ── 8. TASBIH & ISTIGHFAR (سيد الاستغفار والتسبيح)
    DhikrItem(
      id: 'ti1',
      categoryId: 'tasbih_istighfar',
      arabicText:
          'أَسْتَغْفِرُ اللَّهَ الْعَظِيمَ الَّذِي لاَ إِلَهَ إِلاَّ هُوَ الْحَيُّ الْقَيُّومُ وَأَتُوبُ إِلَيْهِ.',
      reference: 'سنن أبي داود (1517)',
      count: 3,
      translation: 'I seek forgiveness from Allah the Almighty.',
      benefit: 'من قالها غُفرت ذنوبه وإن كان فاراً من الزحف.',
    ),
    DhikrItem(
      id: 'ti2',
      categoryId: 'tasbih_istighfar',
      arabicText:
          'كَلِمَتَانِ خَفِيفَتَانِ عَلَى اللِّسَانِ، ثَقِيلَتَانِ فِي الْمِيزَانِ، حَبِيبَتَانِ إِلَى الرَّحْمَنِ: سُبْحَانَ اللَّهِ وَبِحَمْدِهِ، سُبْحَانَ اللَّهِ الْعَظِيمِ.',
      reference: 'صحيح البخاري (6406) ومسلم (2694)',
      count: 100,
      translation: 'SubhanAllah wa bihamdihi, SubhanAllah al-Azeem.',
      benefit: 'ختام كتاب التوحيد وأحب الكلام إلى الله عز وجل.',
    ),
  ];
}
