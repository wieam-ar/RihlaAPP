import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/islamic/screens/adhkar_screen.dart';
import 'package:rihla/features/islamic/screens/islamic_favorites_screen.dart';

import 'package:rihla/features/islamic/screens/tasbih_screen.dart';
import 'package:rihla/features/islamic/services/tasbih_storage_service.dart';
import 'package:rihla/features/islamic/widgets/mini_audio_player_bar.dart';

class IslamicHubScreen extends StatefulWidget {
  const IslamicHubScreen({super.key});

  @override
  State<IslamicHubScreen> createState() => _IslamicHubScreenState();
}

class _IslamicHubScreenState extends State<IslamicHubScreen> {
  int _todayTasbihCount = 0;
  int _lifetimeTasbihCount = 0;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final today = await TasbihStorageService.getTodayCount();
    final lifetime = await TasbihStorageService.getLifetimeCount();
    if (mounted) {
      setState(() {
        _todayTasbihCount = today;
        _lifetimeTasbihCount = lifetime;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F0),
      body: Stack(
        children: [
          // Background geometric decoration
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFF2A9D72).withOpacity(0.06),
              ),
            ),
          ),
          Positioned(
            bottom: 100,
            left: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFC8974A).withOpacity(0.06),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(context),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildHeroBanner(context),
                        const SizedBox(height: 20),
                        _buildSectionHeader('المركز الروحي', 'Spiritual Features'),
                        const SizedBox(height: 14),
                        _buildFeatureGrid(context),
                        const SizedBox(height: 24),
                        const NativeAdWidget(),
                        const SizedBox(height: 24),
                        _buildSectionHeader('إحصائيات الذكر اليومي', 'Tasbih Overview'),
                        const SizedBox(height: 14),
                        _buildTasbihStatsCard(),
                        const SizedBox(height: 24),
                        _buildDailyAyahQuote(),
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Floating Persistent Mini Player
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

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF1C5340).withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.mosque_rounded,
              color: Color(0xFF1C5340),
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'الرّحْلَة الإِسْلَامِيَّة',
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1C5340),
                ),
              ),
              Text(
                'Islamic Spiritual Experience',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF7A9E92),
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const Spacer(),
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE8E2D9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.bookmark_border_rounded,
                color: Color(0xFFC8974A),
                size: 20,
              ),
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const IslamicFavoritesScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF1C5340), Color(0xFF2A9D72)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1C5340).withOpacity(0.3),
            blurRadius: 20,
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
              opacity: 0.12,
              child: Text(
                'الله',
                style: GoogleFonts.amiri(
                  fontSize: 120,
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
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8974A).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFC8974A).withOpacity(0.5),
                    ),
                  ),
                  child: Text(
                    'أَلا بِذِكْرِ اللَّهِ تَطْمَئِنُّ الْقُلُوبُ',
                    style: GoogleFonts.amiri(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFE8B96A),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'أذكار وقرآن وتسابيح مباركة',
                  style: GoogleFonts.amiri(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Unite your heart with daily supplications, Tasbih, and Quran audio recitations.',
                  style: GoogleFonts.lato(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.8),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String titleArabic, String titleEnglish) {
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
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '·  $titleEnglish',
          style: GoogleFonts.lato(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF7A9E92),
          ),
        ),
      ],
    );
  }

  Widget _buildFeatureGrid(BuildContext context) {
    return Column(
      children: [
        // 1. Electronic Tasbih Card
        _HubFeatureCard(
          titleArabic: 'السبحة الإلكترونية',
          titleEnglish: 'Electronic Tasbih Counter',
          description:
              'عدّاد تسبيح تفاعلي رائع مع اهتزاز لمسي وأهداف مخصصة.',
          icon: Icons.fingerprint_rounded,
          gradientColors: const [Color(0xFF1C5340), Color(0xFF2E6F57)],
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TasbihScreen()),
            );
            _loadStats();
          },
        ),
        const SizedBox(height: 14),

        // 2. Adhkar Library Card
        _HubFeatureCard(
          titleArabic: 'الأذكار والأدعية',
          titleEnglish: 'Daily Adhkar & Supplications',
          description:
              'مكتبة أذكار كاملة ومصنّفة بالأحاديث والفضائل والترجمة.',
          icon: Icons.menu_book_rounded,
          gradientColors: const [Color(0xFF2A9D72), Color(0xFF2D6A4F)],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdhkarScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildTasbihStatsCard() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E2D9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'تسبيحات اليوم',
                  style: GoogleFonts.amiri(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF7A9E92),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$_todayTasbihCount',
                  style: GoogleFonts.lato(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: const Color(0xFF1C5340),
                  ),
                ),
                Text(
                  'تكرار مبارك اليوم',
                  style: GoogleFonts.lato(
                      fontSize: 11, color: const Color(0xFF9DB5AF)),
                ),
              ],
            ),
          ),
          Container(height: 44, width: 1, color: const Color(0xFFE8E2D9)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'إجمالي التسبيح',
                    style: GoogleFonts.amiri(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF7A9E92),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_lifetimeTasbihCount',
                    style: GoogleFonts.lato(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFC8974A),
                    ),
                  ),
                  Text(
                    'مجموع التسبيحات المسجلة',
                    style: GoogleFonts.lato(
                        fontSize: 11, color: const Color(0xFF9DB5AF)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyAyahQuote() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFC8974A).withOpacity(0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.format_quote_rounded,
              color: Color(0xFFC8974A), size: 30),
          const SizedBox(height: 6),
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              '«فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي وَلَا تَكْفُرُونِ»',
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1C5340),
                height: 1.6,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'سورة البقرة: 152',
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFC8974A),
            ),
          ),
        ],
      ),
    );
  }
}

class _HubFeatureCard extends StatelessWidget {
  final String titleArabic;
  final String titleEnglish;
  final String description;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _HubFeatureCard({
    required this.titleArabic,
    required this.titleEnglish,
    required this.description,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withOpacity(0.25),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleArabic,
                    style: GoogleFonts.amiri(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    titleEnglish,
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFE8B96A),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: GoogleFonts.lato(
                      fontSize: 11.5,
                      color: Colors.white.withOpacity(0.8),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Colors.white,
                size: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
