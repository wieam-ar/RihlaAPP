import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla_app/core/widgets/hero/hero_banner.dart';
import 'package:rihla_app/core/widgets/hero/surah_card.dart';
import 'package:rihla_app/data/models/surahmodel.dart';
import 'package:rihla_app/data/servives/quran_service.dart';
import 'package:rihla_app/features/quran/surah_read_screen.dart';
import 'package:rihla_app/features/quran/juz_read_screen.dart';
import 'dart:math' as math;

// ─────────────────────────────────────────
//  DESIGN TOKENS
// ─────────────────────────────────────────
class _C {
  static const bg         = Color(0xFFF7F5F2);   // warm white
  static const surface    = Color(0xFFFFFFFF);   // card bg
  static const surfaceAlt = Color(0xFFF0F7F4);   // slightly tinted
  static const green      = Color(0xFF2A9D72);   // emerald accent
  static const greenDeep  = Color(0xFF1A7A55);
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
      final show = _scrollController.offset > 220;
      if (show != _showStickySearch) setState(() => _showStickySearch = show);
    });
    _fetchSurahs();
     SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // top bar
      statusBarIconBrightness: Brightness.dark, // icons black
      
      systemNavigationBarColor: Colors.white, // bottom bar
      systemNavigationBarIconBrightness: Brightness.dark, // icons black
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
      // light status bar icons
      body: Stack(
        children: [
          // Geometric background pattern
          const Positioned.fill(child: _GeometricBg()),

          SafeArea(
            child: Column(
              children: [
                _buildHeader(),
                Expanded(
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: _buildHero()),
                      SliverToBoxAdapter(child: const SizedBox(height: 24)),
                      SliverToBoxAdapter(child: _buildTabs()),
                      SliverToBoxAdapter(child: const SizedBox(height: 16)),
                      SliverToBoxAdapter(child: _buildSearchBar()),
                      SliverToBoxAdapter(child: const SizedBox(height: 12)),
                      SliverToBoxAdapter(child: _buildCountLabel()),
                      SliverToBoxAdapter(child: const SizedBox(height: 10)),
                      _buildSliverContent(),
                      const SliverToBoxAdapter(child: SizedBox(height: 32)),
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
        ],
      ),
    );
  }

  // ─── HEADER ──────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          Container(
            width: 42, height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [_C.greenDeep, _C.green],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: _C.green.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                )
              ],
            ),
            child: const Center(
              child: Text('☽', style: TextStyle(fontSize: 18, color: Colors.white)),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            'Rihla',
            style: GoogleFonts.amiri(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: _C.text,
              letterSpacing: 1,
            ),
          ),
          const Spacer(),
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: _C.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _C.border),
            ),
            child: const Icon(Icons.notifications_none_rounded,
                color: _C.textMuted, size: 20),
          ),
        ],
      ),
    );
  }

  // ─── HERO ────────────────────────────────
  Widget _buildHero() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            colors: [Color(0xFF1A7A55), Color(0xFF2A9D72), Color(0xFF1A7A55)],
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
              // Decorative Arabic calligraphy watermark
              Positioned(
                right: -10, top: -10,
                child: Opacity(
                  opacity: 0.07,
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
              // Gold arc decoration
              Positioned(
                right: 20, bottom: -30,
                child: Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _C.gold.withOpacity(0.2),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 36, bottom: -46,
                child: Container(
                  width: 120, height: 120,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: _C.gold.withOpacity(0.1),
                      width: 1,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _C.gold.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: _C.gold.withOpacity(0.4), width: 1),
                      ),
                      child: Text(
                        '114 Surahs',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _C.goldLight,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Read the\nHoly Quran',
                      style: GoogleFonts.amiri(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Explore all surahs with translations',
                      style: GoogleFonts.lato(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
            Tab(text: 'Surah'),
            Tab(text: 'Juz'),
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
          style: GoogleFonts.lato(
              fontSize: 14, color: _C.text),
          decoration: InputDecoration(
            hintText: 'Search by name, number or translation…',
            hintStyle: GoogleFonts.lato(
                fontSize: 13, color: _C.textMuted),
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
                  style: GoogleFonts.lato(
                      fontSize: 14, color: _C.textMuted)),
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
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: _filteredSurahs.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final surah = _filteredSurahs[index];
        return _SurahCardDark(
          surah: surah,
          index: index,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => SurahReadScreen(surah: surah)),
          ),
        );
      },
    );
  }

  Widget _buildJuzList() {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      physics: const BouncingScrollPhysics(),
      itemCount: 30,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final number = index + 1;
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
//  DARK SURAH CARD
// ─────────────────────────────────────────
class _SurahCardDark extends StatefulWidget {
  final Surah surah;
  final int index;
  final VoidCallback onTap;

  const _SurahCardDark({
    required this.surah,
    required this.index,
    required this.onTap,
  });

  @override
  State<_SurahCardDark> createState() => _SurahCardDarkState();
}

class _SurahCardDarkState extends State<_SurahCardDark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac;
  late final Animation<double> _opacity;
  late final Animation<Offset> _slide;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _ac = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _opacity = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeOut));
    _slide = Tween<Offset>(
            begin: const Offset(0.05, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ac, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: (widget.index * 35).clamp(0, 500)),
        () { if (mounted) _ac.forward(); });
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isMeccan = widget.surah.revelationType.toLowerCase() == 'meccan';

    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) { setState(() => _pressed = false); widget.onTap(); },
          onTapCancel: () => setState(() => _pressed = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            transform: Matrix4.identity()
              ..scale(_pressed ? 0.97 : 1.0),
            transformAlignment: Alignment.center,
            decoration: BoxDecoration(
              color: _pressed ? _C.surfaceAlt : _C.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _pressed
                    ? _C.green.withOpacity(0.5)
                    : _C.border,
                width: 1,
              ),
              boxShadow: _pressed
                  ? [BoxShadow(
                      color: _C.green.withOpacity(0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    )]
                  : [],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                // Number hexagon badge
                _HexBadge(number: widget.surah.number),
                const SizedBox(width: 14),

                // Name info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              widget.surah.englishName,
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
                                  ? const Color(0xFF3A2800)
                                  : const Color(0xFF002A1A),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isMeccan
                                    ? _C.gold.withOpacity(0.4)
                                    : _C.green.withOpacity(0.4),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              isMeccan ? 'Makkah' : 'Madinah',
                              style: GoogleFonts.lato(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                                color: isMeccan ? _C.goldLight : _C.green,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${widget.surah.englishNameTranslation}  ·  ${widget.surah.numberOfAyahs} Ayahs',
                        style: GoogleFonts.lato(
                          fontSize: 11,
                          color: _C.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),

                // Arabic
                Text(
                  widget.surah.name,
                  style: GoogleFonts.amiri(
                    fontSize: 20,
                    color: _C.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 10),

                // Arrow
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: _pressed
                        ? _C.green.withOpacity(0.15)
                        : _C.bg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: _pressed ? _C.green : _C.border,
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 11,
                    color: _pressed ? _C.green : _C.textMuted,
                  ),
                ),
              ],
            ),
          ),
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

    // Draw subtle star/geometric pattern in top right
    for (int i = 0; i < 5; i++) {
      final cx = size.width - 60.0;
      final cy = 120.0;
      final r = 30.0 + i * 22;
      _drawStar(canvas, paint, cx, cy, r);
    }

    // Small pattern bottom left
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