import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/data/models/surahmodel.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/data/servives/quran_service.dart';
import 'package:rihla/features/islamic/screens/adhkar_screen.dart';
import 'package:rihla/features/islamic/screens/islamic_favorites_screen.dart';
import 'package:rihla/features/islamic/screens/islamic_hub_screen.dart';
import 'package:rihla/features/islamic/screens/quran_audio_player_screen.dart';
import 'package:rihla/features/islamic/screens/tasbih_screen.dart';
import 'package:rihla/features/islamic/widgets/mini_audio_player_bar.dart';
import 'package:rihla/features/quran/surah_read_screen.dart';
import 'package:rihla/features/quran/juz_read_screen.dart';
import 'dart:math' as math;

// ─────────────────────────────────────────
//  DESIGN TOKENS
// ─────────────────────────────────────────
class _C {
  static const bg         = Color(0xFFF7F5F2);   // warm white
  static const surface    = Color(0xFFFFFFFF);   // card bg
  static const surfaceAlt = Color(0xFFF0F7F4);   // slightly tinted
  static const green      = Color(0xFF2A9D72);   // emerald accent
  static const greenDeep  = Color(0xFF1C5340);
  static const gold       = Color(0xFFC8974A);   // warm gold
  static const goldLight  = Color(0xFFE8B96A);
  static const text       = Color(0xFF1A1A1A);   // dark text
  static const textMuted  = Color(0xFF7A9E92);
  static const border     = Color(0xFFE8E2D9);
}

// ─────────────────────────────────────────
//  MAIN SCREEN
// ─────────────────────────────────────────
class Quranscreen extends StatefulWidget {
  const Quranscreen({super.key});

  @override
  State<Quranscreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<Quranscreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<Surah> _allSurahs = [];
  List<Surah> _filteredSurahs = [];
  bool _isLoading = true;
  String? _error;
  bool _showStickySearch = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _searchController.addListener(_handleSearch);
    _scrollController.addListener(() {
      final show = _scrollController.offset > 320;
      if (show != _showStickySearch) setState(() => _showStickySearch = show);
    });
    _fetchSurahs();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.white,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchSurahs() async {
    try {
      final surahs = await QuranService.fetchSurahs();
      if (!mounted) return;
      setState(() {
        _allSurahs = surahs;
        _filteredSurahs = surahs;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load. Check your connection.';
        _isLoading = false;
      });
    }
  }

  void _handleSearch() {
    final q = _searchController.text.toLowerCase().trim();
    setState(() {
      _filteredSurahs = q.isEmpty
          ? _allSurahs
          : _allSurahs.where((s) =>
              s.englishName.toLowerCase().contains(q) ||
              s.englishNameTranslation.toLowerCase().contains(q) ||
              s.name.contains(q) ||
              s.number.toString().contains(q)).toList();
    });
  }

  // ─── BUILD ───────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 255, 255, 255),
      body: Stack(
        children: [
          // Geometric background pattern
          const Positioned.fill(child: _GeometricBg()),

          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: _buildHero()),
                      SliverToBoxAdapter(child: const SizedBox(height: 14)),
                      SliverToBoxAdapter(child: _buildSpiritualQuickBar()),
                      SliverToBoxAdapter(child: const SizedBox(height: 16)),
                      SliverToBoxAdapter(child: _buildTabs()),
                      SliverToBoxAdapter(child: const SizedBox(height: 16)),
                      SliverToBoxAdapter(child: _buildSearchBar()),
                      SliverToBoxAdapter(child: const SizedBox(height: 12)),
                      SliverToBoxAdapter(child: _buildCountLabel()),
                      SliverToBoxAdapter(child: const SizedBox(height: 10)),
                      _buildSliverContent(),
                      const SliverToBoxAdapter(child: SizedBox(height: 90)),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sticky search overlay
          if (_showStickySearch)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              left: 0,
              right: 0,
              child: _StickySearchBar(controller: _searchController),
            ),

          // Floating Persistent Audio Player Bar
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

  // ─── HERO ────────────────────────────────
  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const IslamicHubScreen()),
        ),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [_C.greenDeep, _C.greenDeep, Color(0xFF2A9D72)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(color: _C.greenDeep.withOpacity(0.6), width: 1),
            boxShadow: [
              BoxShadow(
                color: _C.green.withOpacity(0.2),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                Positioned(
                  right: -10, top: -10,
                  child: Opacity(
                    opacity: 0.08,
                    child: Text(
                      'القرآن\nالكريم',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.amiri(
                        fontSize: 72,
                        color: _C.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: _C.gold.withOpacity(0.18),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: _C.gold.withOpacity(0.4), width: 1),
                              ),
                              child: Text(
                                'المركز الروحي · Islamic Center',
                                style: GoogleFonts.lato(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: _C.goldLight,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'القرآن والأذكار والتسابيح',
                              style: GoogleFonts.amiri(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                height: 1.2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'إجلال القرآن، التلاوات، الأذكار، والسبحة',
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                color: Colors.white.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.15),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.25),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ─── SPIRITUAL QUICK ACCESS BAR ─────────
  Widget _buildSpiritualQuickBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: _QuickChip(
              title: 'السبحة الإلكترونية',
              icon: Icons.fingerprint_rounded,
              color: const Color(0xFF1C5340),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TasbihScreen()),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _QuickChip(
              title: 'الأذكار والأدعية',
              icon: Icons.menu_book_rounded,
              color: const Color(0xFF2A9D72),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AdhkarScreen()),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _QuickChip(
              title: 'المفضلة',
              icon: Icons.bookmark_rounded,
              color: const Color(0xFFC8974A),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const IslamicFavoritesScreen()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TABS ─────────────────────────────────
  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            gradient: const LinearGradient(
              colors: [_C.greenDeep, _C.green],
            ),
            borderRadius: BorderRadius.circular(13),
            boxShadow: [
              BoxShadow(
                color: _C.green.withOpacity(0.4),
                blurRadius: 8,
                offset: const Offset(0, 2),
              )
            ],
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: _C.textMuted,
          labelStyle: GoogleFonts.lato(
              fontSize: 14, fontWeight: FontWeight.w700),
          unselectedLabelStyle: GoogleFonts.lato(
              fontSize: 14, fontWeight: FontWeight.w600),
          dividerColor: Colors.transparent,
          padding: const EdgeInsets.all(4),
          tabs: const [
            Tab(text: 'Surahs (السور)'),
            Tab(text: 'Juz (الأجزاء)'),
          ],
        ),
      ),
    );
  }

  // ─── SEARCH ───────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        child: TextField(
          controller: _searchController,
          style: GoogleFonts.lato(fontSize: 14, color: _C.text),
          decoration: InputDecoration(
            hintText: 'Search by name, number or translation…',
            hintStyle: GoogleFonts.lato(fontSize: 13, color: _C.textMuted),
            prefixIcon: const Icon(Icons.search_rounded,
                color: _C.textMuted, size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? GestureDetector(
                    onTap: () => _searchController.clear(),
                    child: const Icon(Icons.close_rounded,
                        color: _C.textMuted, size: 18),
                  )
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  // ─── COUNT LABEL ──────────────────────────
  Widget _buildCountLabel() {
    if (_isLoading) return const SizedBox();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Container(
            width: 4, height: 14,
            decoration: BoxDecoration(
              color: _C.green,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${_filteredSurahs.length} Surah${_filteredSurahs.length != 1 ? 's' : ''}',
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _C.textMuted,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  // ─── CONTENT ──────────────────────────────
  Widget _buildSliverContent() {
    if (_isLoading) {
      return const SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PulsingLoader(),
              SizedBox(height: 16),
              Text('Loading Surahs…',
                  style: TextStyle(color: _C.textMuted, fontSize: 13)),
            ],
          ),
        ),
      );
    }

    if (_error != null) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('⚠️', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              Text(_error!,
                  style: GoogleFonts.lato(fontSize: 14, color: _C.textMuted)),
              const SizedBox(height: 16),
              _GreenButton(
                label: 'Retry',
                onTap: () {
                  setState(() {
                    _isLoading = true;
                    _error = null;
                  });
                  _fetchSurahs();
                },
              ),
            ],
          ),
        ),
      );
    }

    return SliverFillRemaining(
      child: TabBarView(
        controller: _tabController,
        children: [
          _buildSurahList(),
          _buildJuzList(),
        ],
      ),
    );
  }

  Widget _buildSurahList() {
    if (_filteredSurahs.isEmpty) {
      return Center(
        child: Text('No surahs found.',
            style: GoogleFonts.lato(color: _C.textMuted)),
      );
    }
    // +1 slot reserved for an in-feed native ad after the 10th surah.
    final hasAdSlot = _filteredSurahs.length > 10;
    final itemCount = _filteredSurahs.length + (hasAdSlot ? 1 : 0);
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (hasAdSlot && index == 10) {
          return const NativeAdWidget();
        }
        final surah = _filteredSurahs[hasAdSlot && index > 10 ? index - 1 : index];
        return _SurahCardItem(
          surah: surah,
          index: index,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SurahReadScreen(surah: surah)),
          ),
          onPlayAudio: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => QuranAudioPlayerScreen(surah: surah)),
          ),
        );
      },
    );
  }

  Widget _buildJuzList() {
    // +1 slot reserved for an in-feed native ad after the 10th juz.
    const hasAdSlot = true;
    const itemCount = 30 + 1;
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (hasAdSlot && index == 10) {
          return const NativeAdWidget();
        }
        final number = hasAdSlot && index > 10 ? index - 1 : index + 1;
        return _JuzCardDark(
          number: number,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => JuzReadScreen(juzNumber: number)),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────
//  QUICK CHIP
// ─────────────────────────────────────────
class _QuickChip extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickChip({
    required this.title,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              title,
              textAlign: TextAlign.center,
              style: GoogleFonts.amiri(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  SURAH CARD ITEM WITH AUDIO & READ ACTIONS
// ─────────────────────────────────────────
class _SurahCardItem extends StatelessWidget {
  final Surah surah;
  final int index;
  final VoidCallback onTap;
  final VoidCallback onPlayAudio;

  const _SurahCardItem({
    required this.surah,
    required this.index,
    required this.onTap,
    required this.onPlayAudio,
  });

  @override
  Widget build(BuildContext context) {
    final isMeccan = surah.revelationType.toLowerCase() == 'meccan';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            // Hexagon Badge
            _HexBadge(number: surah.number),
            const SizedBox(width: 12),

            // Surah details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          surah.englishName,
                          style: GoogleFonts.lato(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _C.text,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isMeccan
                              ? const Color(0xFFFFF7E6)
                              : const Color(0xFFE6F7F0),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isMeccan ? 'Makkah' : 'Madinah',
                          style: GoogleFonts.lato(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: isMeccan ? _C.gold : _C.green,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${surah.englishNameTranslation}  ·  ${surah.numberOfAyahs} Ayahs',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      color: _C.textMuted,
                    ),
                  ),
                ],
              ),
            ),

            // Arabic Surah Name
            Text(
              surah.name,
              style: GoogleFonts.amiri(
                fontSize: 20,
                color: _C.gold,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),

            // Quick Audio Play Button
            IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: _C.green.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 18,
                  color: _C.greenDeep,
                ),
              ),
              onPressed: onPlayAudio,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  JUZ CARD DARK
// ─────────────────────────────────────────
class _JuzCardDark extends StatelessWidget {
  final int number;
  final VoidCallback onTap;
  const _JuzCardDark({required this.number, required this.onTap});

  static const _arabicNames = [
    'الأول','الثاني','الثالث','الرابع','الخامس','السادس','السابع','الثامن',
    'التاسع','العاشر','الحادي عشر','الثاني عشر','الثالث عشر','الرابع عشر',
    'الخامس عشر','السادس عشر','السابع عشر','الثامن عشر','التاسع عشر',
    'العشرون','الحادي والعشرون','الثاني والعشرون','الثالث والعشرون',
    'الرابع والعشرون','الخامس والعشرون','السادس والعشرون','السابع والعشرون',
    'الثامن والعشرون','التاسع والعشرون','الثلاثون',
  ];

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _C.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _C.border),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        child: Row(
          children: [
            _HexBadge(number: number),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Juz $number',
                      style: GoogleFonts.lato(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: _C.text)),
                  Text('Part $number of 30',
                      style: GoogleFonts.lato(
                          fontSize: 11, color: _C.textMuted)),
                ],
              ),
            ),
            Text(
              'جزء ${_arabicNames[number - 1]}',
              style: GoogleFonts.amiri(fontSize: 16, color: _C.gold),
            ),
            const SizedBox(width: 10),
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _C.border),
              ),
              child: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 11, color: _C.textMuted),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  HEX NUMBER BADGE
// ─────────────────────────────────────────
class _HexBadge extends StatelessWidget {
  final int number;
  const _HexBadge({required this.number});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 40, height: 40,
      child: CustomPaint(
        painter: _HexPainter(),
        child: Center(
          child: Text(
            '$number',
            style: GoogleFonts.lato(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: _C.gold,
            ),
          ),
        ),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.gold.withOpacity(0.12)
      ..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..color = _C.gold.withOpacity(0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final path = _hexPath(size);
    canvas.drawPath(path, paint);
    canvas.drawPath(path, strokePaint);
  }

  Path _hexPath(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width / 2 * 0.9;
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 6;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) path.moveTo(x, y); else path.lineTo(x, y);
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────
//  GEOMETRIC BACKGROUND
// ─────────────────────────────────────────
class _GeometricBg extends StatelessWidget {
  const _GeometricBg();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _GeometricPainter());
  }
}

class _GeometricPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF2A9D72).withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    for (int i = 0; i < 5; i++) {
      final cx = size.width - 60.0;
      final cy = 120.0;
      final r = 30.0 + i * 22;
      _drawStar(canvas, paint, cx, cy, r);
    }

    final paint2 = Paint()
      ..color = const Color(0xFFC8974A).withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (int i = 0; i < 3; i++) {
      final r = 20.0 + i * 16;
      _drawStar(canvas, paint2, 40, size.height - 100, r);
    }
  }

  void _drawStar(Canvas canvas, Paint paint, double cx, double cy, double r) {
    final path = Path();
    for (int i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i;
      final innerR = r * 0.5;
      final outerX = cx + r * math.cos(angle);
      final outerY = cy + r * math.sin(angle);
      final innerAngle = angle + math.pi / 8;
      final innerX = cx + innerR * math.cos(innerAngle);
      final innerY = cy + innerR * math.sin(innerAngle);
      if (i == 0) { path.moveTo(outerX, outerY); }
      else { path.lineTo(outerX, outerY); }
      path.lineTo(innerX, innerY);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────
//  STICKY SEARCH BAR OVERLAY
// ─────────────────────────────────────────
class _StickySearchBar extends StatelessWidget {
  final TextEditingController controller;
  const _StickySearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: _C.surface.withOpacity(0.96),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        style: GoogleFonts.lato(fontSize: 14, color: _C.text),
        decoration: InputDecoration(
          hintText: 'Search surah…',
          hintStyle: GoogleFonts.lato(fontSize: 13, color: _C.textMuted),
          prefixIcon: const Icon(Icons.search_rounded,
              color: _C.textMuted, size: 20),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  PULSING LOADER
// ─────────────────────────────────────────
class _PulsingLoader extends StatefulWidget {
  const _PulsingLoader();
  @override
  State<_PulsingLoader> createState() => _PulsingLoaderState();
}

class _PulsingLoaderState extends State<_PulsingLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.8, end: 1.2)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _ac.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: 52, height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            colors: [_C.greenDeep, _C.green],
          ),
          boxShadow: [
            BoxShadow(
              color: _C.green.withOpacity(0.4),
              blurRadius: 16,
            )
          ],
        ),
        child: const Center(
          child: Text('☽', style: TextStyle(fontSize: 22, color: Colors.white)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
//  GREEN BUTTON
// ─────────────────────────────────────────
class _GreenButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _GreenButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [_C.greenDeep, _C.green],
          ),
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: _C.green.withOpacity(0.35),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Text(
          label,
          style: GoogleFonts.lato(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}
