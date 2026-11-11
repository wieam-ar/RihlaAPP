import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:rihla/data/models/category.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/data/servives/quran_service.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/screens/adhkar_detail_screen.dart';
import 'package:rihla/features/islamic/screens/adhkar_screen.dart';
import 'package:rihla/features/islamic/screens/hijri_calendar_screen.dart';
import 'package:rihla/features/islamic/screens/islamic_favorites_screen.dart';
import 'package:rihla/features/islamic/screens/names_of_allah_screen.dart';
import 'package:rihla/features/islamic/screens/quran_audio_player_screen.dart';
import 'package:rihla/features/islamic/screens/tasbih_screen.dart';
import 'package:rihla/features/islamic/services/adhkar_data_service.dart';
import 'package:rihla/features/islamic/services/hijri_date_service.dart';
import 'package:rihla/features/islamic/services/quran_audio_service.dart';
import 'package:rihla/features/islamic/services/quran_bookmarks_service.dart';
import 'package:rihla/features/islamic/services/tasbih_storage_service.dart';
import 'package:rihla/features/islamic/widgets/adhkar_card_widget.dart';
import 'package:rihla/features/islamic/widgets/mini_audio_player_bar.dart';
import 'package:rihla/features/quran/surah_read_screen.dart';

class HomeScreen extends StatefulWidget {
  final List<Category> categories;
  const HomeScreen({super.key, required this.categories});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _todayTasbihCount = 0;
  Map<String, dynamic> _lastReadData = {};
  List<DhikrItem> _featuredAdhkar = [];
  bool _loading = true;

  String? get _firstName {
    final name = FirebaseAuth.instance.currentUser?.displayName?.trim();
    if (name == null || name.isEmpty) return null;
    return name.split(' ').first;
  }

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final tasbihCount = await TasbihStorageService.getTodayCount();
    final lastRead = await QuranBookmarksService.getLastReadPosition();
    final morningAdhkar = AdhkarDataService.getAdhkarByCategory('morning');

    if (mounted) {
      setState(() {
        _todayTasbihCount = tasbihCount;
        _lastReadData = lastRead;
        _featuredAdhkar = morningAdhkar.take(3).toList();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8F6F0),
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF1C5340)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F0),
      body: Stack(
        children: [
          SafeArea(
            child: RefreshIndicator(
              color: const Color(0xFF1C5340),
              onRefresh: _loadAllData,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 12),

                    // SECTION A — WELCOME SECTION
                    _buildWelcomeSection(),

                    const SizedBox(height: 20),

                    // SECTION B — DAILY SPIRITUAL PROGRESS
                    _buildSpiritualProgressSection(),

                    const SizedBox(height: 24),

                    // SECTION C — QUICK ACCESS ISLAMIC CARDS
                    _buildSectionTitle('الخدمات الإسلامية الرئيسية', 'Main Spiritual Features'),
                    const SizedBox(height: 12),
                    _buildQuickAccessGrid(),

                    const SizedBox(height: 24),

                    // SECTION C2 — NATIVE AD (blends with the design)
                    const NativeAdWidget(),

                    const SizedBox(height: 24),

                    // SECTION D — DAILY ADHKAR SELECTION
                    _buildSectionTitle('أذكار اليوم المبارك', 'Daily Supplications'),
                    const SizedBox(height: 12),
                    _buildDailyAdhkarSection(),

                    const SizedBox(height: 24),

                    // SECTION E — CONTINUE READING QURAN
                    _buildSectionTitle('متابعة قراءة القرآن', 'Continue Reading'),
                    const SizedBox(height: 12),
                    _buildContinueQuranCard(),

                    const SizedBox(height: 24),

                    // SECTION F — LISTEN TO QURAN
                    _buildSectionTitle('تلاوات خاشعة', 'Quran Audio Recitation'),
                    const SizedBox(height: 12),
                    _buildFeaturedReciterCard(),

                    const SizedBox(height: 24),

                    // SECTION G — MORE ISLAMIC CONTENT
                    _buildSectionTitle('محتوى روحي إضافي', 'More Content'),
                    const SizedBox(height: 12),
                    _buildMoreContentCards(),

                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ),

          // Persistent Mini Audio Player
          const Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: MiniAudioPlayerBar(),
          ),
        ],
      ),
    );
  }

  // ── SECTION A: WELCOME SECTION ──────────────────────────────────────────
  Widget _buildWelcomeSection() {
    final hijriDate = HijriDateService.getTodayHijriFormatted();
    final greeting = HijriDateService.getDynamicIslamicGreeting();
    final name = _firstName;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C5340), Color(0xFF2A9D72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C5340).withOpacity(0.3),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: -20,
            bottom: -20,
            child: Opacity(
              opacity: 0.08,
              child: Text(
                'الرحلة',
                style: GoogleFonts.amiri(
                  fontSize: 100,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'السَّلاَمُ عَلَيْكُمْ وَرَحْمَةُ اللهِ وَبَرَكَاتُهُ',
                        style: GoogleFonts.amiri(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFE8B96A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        hijriDate,
                        style: GoogleFonts.amiri(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  name != null ? '$greeting، $name' : greeting,
                  style: GoogleFonts.amiri(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 12),

                // Daily Quran Verse Quote
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFC8974A).withOpacity(0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.format_quote_rounded,
                          color: Color(0xFFC8974A), size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '«أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ» — سورة الرعد: 28',
                          style: GoogleFonts.amiri(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── SECTION B: DAILY SPIRITUAL PROGRESS ──────────────────────────────────
  Widget _buildSpiritualProgressSection() {
    final morningList = AdhkarDataService.getAdhkarByCategory('morning');
    final completedMorning = morningList.where((i) => i.isCompleted).length;
    final totalMorning = morningList.length;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8E2D9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'الإنجاز الروحي اليومي',
            style: GoogleFonts.amiri(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1C5340),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _ProgressTile(
                  icon: Icons.fingerprint_rounded,
                  title: 'تسبيح اليوم',
                  value: '$_todayTasbihCount',
                  color: const Color(0xFF2A9D72),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProgressTile(
                  icon: Icons.wb_sunny_rounded,
                  title: 'أذكار الصباح',
                  value: '$completedMorning / $totalMorning ذِكْر',
                  color: const Color(0xFFC8974A),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ProgressTile(
                  icon: Icons.menu_book_rounded,
                  title: 'القرآن الكريم',
                  value: 'سورة ${_lastReadData['surahName'] ?? 'الفاتحة'}',
                  color: const Color(0xFF1C5340),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── SECTION C: QUICK ACCESS MAIN ISLAMIC FEATURES ─────────────────────────
  Widget _buildQuickAccessGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 4,
      crossAxisSpacing: 10,
      mainAxisSpacing: 12,
      childAspectRatio: 0.85,
      children: [
        _QuickAccessItem(
          title: 'السبحة',
          icon: Icons.fingerprint_rounded,
          color: const Color(0xFF1C5340),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TasbihScreen()),
          ),
        ),
        _QuickAccessItem(
          title: 'أذكار الصباح',
          icon: Icons.wb_sunny_rounded,
          color: const Color(0xFFC8974A),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdhkarDetailScreen(
                category: AdhkarDataService.categories.firstWhere(
                  (c) => c.id == 'morning',
                ),
              ),
            ),
          ),
        ),
        _QuickAccessItem(
          title: 'أذكار المساء',
          icon: Icons.nights_stay_rounded,
          color: const Color(0xFF2A9D72),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdhkarDetailScreen(
                category: AdhkarDataService.categories.firstWhere(
                  (c) => c.id == 'evening',
                ),
              ),
            ),
          ),
        ),
        _QuickAccessItem(
          title: 'أذكار الصلاة',
          icon: Icons.mosque_rounded,
          color: const Color(0xFF1C5340),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdhkarDetailScreen(
                category: AdhkarDataService.categories.firstWhere(
                  (c) => c.id == 'post_prayer',
                ),
              ),
            ),
          ),
        ),
        _QuickAccessItem(
          title: 'القرآن الكريم',
          icon: Icons.menu_book_rounded,
          color: const Color(0xFF2D6A4F),
          onTap: () async {
            final surahs = await QuranService.fetchSurahs();
            if (mounted && surahs.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SurahReadScreen(surah: surahs.first),
                ),
              );
            }
          },
        ),
        _QuickAccessItem(
          title: 'تلاوات القرآن',
          icon: Icons.record_voice_over_rounded,
          color: const Color(0xFFC8974A),
          onTap: () async {
            final surahs = await QuranService.fetchSurahs();
            if (mounted && surahs.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => QuranAudioPlayerScreen(surah: surahs.first),
                ),
              );
            }
          },
        ),
        _QuickAccessItem(
          title: 'المفضلة',
          icon: Icons.favorite_rounded,
          color: const Color(0xFFC4705F),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const IslamicFavoritesScreen()),
          ),
        ),
        _QuickAccessItem(
          title: 'أذكار النوم',
          icon: Icons.bedtime_rounded,
          color: const Color(0xFF1C5340),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdhkarDetailScreen(
                category: AdhkarDataService.categories.firstWhere(
                  (c) => c.id == 'sleep',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── SECTION D: DAILY ADHKAR SECTION ─────────────────────────────────────
  Widget _buildDailyAdhkarSection() {
    return Column(
      children: [
        ..._featuredAdhkar.map((item) {
          return AdhkarCardWidget(
            item: item,
            onFavoriteChanged: _loadAllData,
          );
        }),
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF1C5340), width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            icon: const Icon(Icons.auto_stories_rounded,
                color: Color(0xFF1C5340), size: 18),
            label: Text(
              'عرض جميع الأذكار والأدعية',
              style: GoogleFonts.amiri(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C5340),
              ),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AdhkarScreen()),
            ),
          ),
        ),
      ],
    );
  }

  // ── SECTION E: CONTINUE READING QURAN ─────────────────────────────────────
  Widget _buildContinueQuranCard() {
    final surahName = _lastReadData['surahName'] as String? ?? 'الفاتحة';
    final surahNum = _lastReadData['surahNumber'] as int? ?? 1;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE8E2D9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFC8974A).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Color(0xFFC8974A),
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'آخر موضع قراءة',
                  style: GoogleFonts.lato(
                    fontSize: 11.5,
                    color: const Color(0xFF7A9E92),
                  ),
                ),
                Text(
                  'سورة $surahName (السورة رقم $surahNum)',
                  style: GoogleFonts.amiri(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1C5340),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1C5340),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            onPressed: () async {
              final surahs = await QuranService.fetchSurahs();
              final target = surahs.firstWhere(
                (s) => s.number == surahNum,
                orElse: () => surahs.first,
              );
              if (mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SurahReadScreen(surah: target),
                  ),
                );
              }
            },
            child: Text(
              'متابعة القراءة',
              style: GoogleFonts.amiri(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── SECTION F: FEATURED QURAN RECITER ─────────────────────────────────────
  Widget _buildFeaturedReciterCard() {
    final reciter = QuranAudioService.availableReciters.first;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF1C5340),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C5340).withOpacity(0.3),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFC8974A).withOpacity(0.2),
              border: Border.all(
                color: const Color(0xFFC8974A),
                width: 1.5,
              ),
            ),
            child: const Icon(
              Icons.record_voice_over_rounded,
              color: Color(0xFFC8974A),
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reciter.nameArabic,
                  style: GoogleFonts.amiri(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'تلاوة عذبة وخاشعة بصوت القارئ',
                  style: GoogleFonts.lato(
                    fontSize: 11.5,
                    color: Colors.white.withOpacity(0.75),
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFC8974A),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 20),
            label: Text(
              'استمع الآن',
              style: GoogleFonts.amiri(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () async {
              final surahs = await QuranService.fetchSurahs();
              if (mounted && surahs.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => QuranAudioPlayerScreen(surah: surahs.first),
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  // ── SECTION G: MORE ISLAMIC CONTENT ──────────────────────────────────────
  Widget _buildMoreContentCards() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MoreCardTile(
                title: 'أسماء الله الحسنى',
                subtitle: '99 اسماً ومعانيها العظيمة',
                icon: Icons.stars_rounded,
                color: const Color(0xFFC8974A),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const NamesOfAllahScreen()),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MoreCardTile(
                title: 'التقويم الهجري',
                subtitle: 'التاريخ والمناسبات الإسلامية',
                icon: Icons.calendar_month_rounded,
                color: const Color(0xFF2A9D72),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => const HijriCalendarScreen()),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionTitle(String titleArabic, String titleEnglish) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFFC8974A),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          titleArabic,
          style: GoogleFonts.amiri(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            '· $titleEnglish',
            style: GoogleFonts.lato(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF7A9E92),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _ProgressTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _ProgressTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.18)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(
            title,
            style: GoogleFonts.amiri(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7A9E92),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            textAlign: TextAlign.center,
            style: GoogleFonts.amiri(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAccessItem extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickAccessItem({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: color.withOpacity(0.25)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.amiri(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF1A1A1A),
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreCardTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _MoreCardTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE8E2D9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: GoogleFonts.amiri(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C5340),
              ),
            ),
            Text(
              subtitle,
              style: GoogleFonts.lato(
                fontSize: 10.5,
                color: const Color(0xFF7A9E92),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
