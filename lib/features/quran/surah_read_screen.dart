import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla_app/data/models/surahmodel.dart';
import 'package:rihla_app/data/servives/quran_service.dart';

class SurahReadScreen extends StatefulWidget {
  final Surah surah;
  const SurahReadScreen({super.key, required this.surah});

  @override
  State<SurahReadScreen> createState() => _SurahReadScreenState();
}

class _SurahReadScreenState extends State<SurahReadScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;
  List<dynamic> _ayahs = [];
  double _fontSize = 26;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fetchAyahs();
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
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchAyahs() async {
    try {
      final result = await QuranService.fetchSurahAyahs(widget.surah.number);
      if (!mounted) return;
      setState(() {
        _ayahs = result;
        _isLoading = false;
      });
      _fadeCtrl.forward();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load surah.';
        _isLoading = false;
      });
    }
  }

  /// All ayahs joined into one continuous flowing string,
  /// with embedded Unicode end-of-ayah markers ۝ number ۝
  String _buildFlowingText() {
    final buffer = StringBuffer();
    for (final ayah in _ayahs) {
      final text   = ayah['text'] as String;
      final number = ayah['numberInSurah'] as int;
      buffer.write('$text \u06DD$number\u06DD ');
    }
    return buffer.toString().trim();
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildSurahHeader(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  // ─── TOP BAR ──────────────────────────────────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Row(
        children: [
          _CircleBtn(
            icon: Icons.arrow_back_ios_new_rounded,
            onTap: () => Navigator.pop(context),
          ),
          const Spacer(),
          _CircleBtn(
            icon: Icons.text_decrease_rounded,
            onTap: () =>
                setState(() => _fontSize = (_fontSize - 2).clamp(18, 42)),
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: Icons.text_increase_rounded,
            onTap: () =>
                setState(() => _fontSize = (_fontSize + 2).clamp(18, 42)),
          ),
          const SizedBox(width: 6),
          _CircleBtn(icon: Icons.bookmark_border_rounded, onTap: () {}),
        ],
      ),
    );
  }

  // ─── SURAH HEADER ─────────────────────────────────────────────────────────
  Widget _buildSurahHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        children: [
          _DecorativeDivider(),
          const SizedBox(height: 16),

          // Arabic surah name
          Text(
            widget.surah.name,
            style: const TextStyle(
              fontFamily: 'Uthmanic',
              fontSize: 34,
              color: Color(0xFF2C5F4A),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),

          // English name
          Text(
            widget.surah.englishName.toUpperCase(),
            style: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF3D3D3D),
              letterSpacing: 2.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '"${widget.surah.englishNameTranslation}"',
            style: GoogleFonts.lato(
              fontSize: 11,
              color: const Color(0xFF9A8C7A),
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 10),

          // Meta pills
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _MetaPill(label: widget.surah.revelationType),
              const SizedBox(width: 8),
              _MetaPill(label: '${widget.surah.numberOfAyahs} Ayahs'),
              const SizedBox(width: 8),
              _MetaPill(label: 'Surah ${widget.surah.number}'),
            ],
          ),
          const SizedBox(height: 14),

          // Basmala — skip for Al-Fatiha (1) and At-Tawbah (9)
          if (widget.surah.number != 1 && widget.surah.number != 9)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Uthmanic',
                  fontSize: _fontSize * 0.82,
                  color: const Color(0xFF2C5F4A),
                  height: 2,
                ),
              ),
            ),

          _DecorativeDivider(),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  // ─── BODY ─────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 34, height: 34,
              child: CircularProgressIndicator(
                color: const Color(0xFF2C5F4A),
                strokeWidth: 2,
              ),
            ),
            const SizedBox(height: 14),
            Text('Loading…',
                style: GoogleFonts.lato(
                    fontSize: 13, color: const Color(0xFF9A8C7A))),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('⚠️', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 12),
            Text(_error!,
                style: GoogleFonts.lato(
                    fontSize: 14, color: const Color(0xFF9A8C7A))),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () {
                setState(() { _isLoading = true; _error = null; });
                _fetchAyahs();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C5F4A),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text('Retry',
                    style: GoogleFonts.lato(
                        color: Colors.white,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      );
    }

    return FadeTransition(
      opacity: _fadeAnim,
      child: _buildMushafPage(),
    );
  }

  // ─── MUSHAF FLOWING PAGE ──────────────────────────────────────────────────
  Widget _buildMushafPage() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 80),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Text(
          _buildFlowingText(),
          textAlign: TextAlign.justify,
          style: TextStyle(
            fontFamily: 'Uthmanic',
            fontSize: _fontSize,
            height: 2.2,
            color: const Color(0xFF1A1A1A),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  DECORATIVE DIVIDER
// ─────────────────────────────────────────────────────────────────────────────
class _DecorativeDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Colors.transparent,
                const Color(0xFFC8974A).withOpacity(0.4),
                const Color(0xFFC8974A),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.star_rounded,
              size: 11, color: const Color(0xFFC8974A)),
        ),
        Expanded(
          child: Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                const Color(0xFFC8974A),
                const Color(0xFFC8974A).withOpacity(0.4),
                Colors.transparent,
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  META PILL
// ─────────────────────────────────────────────────────────────────────────────
class _MetaPill extends StatelessWidget {
  final String label;
  const _MetaPill({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF4EFE4),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFC8974A).withOpacity(0.25), width: 1),
      ),
      child: Text(
        label,
        style: GoogleFonts.lato(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF6B5E4E),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CIRCLE BUTTON
// ─────────────────────────────────────────────────────────────────────────────
class _CircleBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: const Color(0xFFE0D8C8), width: 1),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 16, color: const Color(0xFF4A4A4A)),
      ),
    );
  }
}