import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/data/servives/quran_service.dart';

class JuzReadScreen extends StatefulWidget {
  final int juzNumber;
  const JuzReadScreen({super.key, required this.juzNumber});

  @override
  State<JuzReadScreen> createState() => _JuzReadScreenState();
}

class _JuzReadScreenState extends State<JuzReadScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  String? _error;
  List<dynamic> _ayahs = [];
  double _fontSize = 26;

  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  static const _juzArabicNames = [
    'الأول','الثاني','الثالث','الرابع','الخامس',
    'السادس','السابع','الثامن','التاسع','العاشر',
    'الحادي عشر','الثاني عشر','الثالث عشر','الرابع عشر','الخامس عشر',
    'السادس عشر','السابع عشر','الثامن عشر','التاسع عشر','العشرون',
    'الحادي والعشرون','الثاني والعشرون','الثالث والعشرون',
    'الرابع والعشرون','الخامس والعشرون','السادس والعشرون',
    'السابع والعشرون','الثامن والعشرون','التاسع والعشرون','الثلاثون',
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeIn);
    _fetchJuz();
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

  Future<void> _fetchJuz() async {
    try {
      final result = await QuranService.fetchJuz(widget.juzNumber);
      if (!mounted) return;
      setState(() {
        _ayahs = result;
        _isLoading = false;
      });
      _fadeCtrl.forward();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load juz.';
        _isLoading = false;
      });
    }
  }

  String get _arabicName => _juzArabicNames[widget.juzNumber - 1];

  String _toArabicDigits(int number) {
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabic  = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String str = number.toString();
    for (int i = 0; i < english.length; i++) {
      str = str.replaceAll(english[i], arabic[i]);
    }
    return str;
  }

  /// All ayahs as one continuous flowing string with inline ayah markers
  String _buildFlowingText() {
    final buffer = StringBuffer();
    String? lastSurah;

    for (final ayah in _ayahs) {
      final text       = ayah['text'] as String;
      final number     = ayah['numberInSurah'] as int;
      final surahName  = ayah['surah']?['name'] as String? ?? '';

      // Insert surah name header inline when surah changes
      if (surahName != lastSurah && surahName.isNotEmpty) {
        if (lastSurah != null) buffer.write('\n\n');
        buffer.write('── $surahName ──\n\n');
        lastSurah = surahName;
      }

      final arabicNum = _toArabicDigits(number);
      buffer.write('$text ﴿$arabicNum﴾ ');
    }
    return buffer.toString().trim();
  }

  // ─── BUILD ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const SafeArea(child: AdaptiveBannerAdWidget()),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            _buildJuzHeader(),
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

  // ─── JUZ HEADER ───────────────────────────────────────────────────────────
  Widget _buildJuzHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Column(
        children: [
          _DecorativeDivider(),
          const SizedBox(height: 16),

          // Arabic juz name
          Text(
            'الجزء $_arabicName',
            style: const TextStyle(
              fontFamily: 'Uthmanic',
              fontSize: 34,
              color: Color(0xFF2C5F4A),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),

          Text(
            'JUZ ${widget.juzNumber}',
            style: GoogleFonts.lato(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF3D3D3D),
              letterSpacing: 3,
            ),
          ),
          const SizedBox(height: 10),

          // Meta pills
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _MetaPill(label: 'Part ${widget.juzNumber} of 30'),
              if (!_isLoading && _error == null) ...[
                const SizedBox(width: 8),
                _MetaPill(label: '${_ayahs.length} Ayahs'),
              ],
            ],
          ),
          const SizedBox(height: 14),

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
            Text(
              'Loading Juz ${widget.juzNumber}…',
              style: GoogleFonts.lato(
                  fontSize: 13, color: const Color(0xFF9A8C7A)),
            ),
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
                _fetchJuz();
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
    final fullText = _buildFlowingText();

    // Split into segments: surah headers vs ayah text blocks
    final segments = _parseSegments(fullText);

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 80),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: segments.map((seg) {
          if (seg.isHeader) {
            return _SurahInlineHeader(name: seg.text);
          }
          return Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              seg.text,
              textAlign: TextAlign.justify,
              style: TextStyle(
                fontFamily: 'Uthmanic',
                fontSize: _fontSize,
                height: 2.2,
                color: const Color(0xFF1A1A1A),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  List<_Segment> _parseSegments(String text) {
    final lines = text.split('\n\n');
    final segments = <_Segment>[];
    for (final line in lines) {
      if (line.startsWith('── ') && line.endsWith(' ──')) {
        final name = line.replaceAll('── ', '').replaceAll(' ──', '').trim();
        segments.add(_Segment(text: name, isHeader: true));
      } else if (line.trim().isNotEmpty) {
        segments.add(_Segment(text: line.trim(), isHeader: false));
      }
    }
    return segments;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SEGMENT MODEL
// ─────────────────────────────────────────────────────────────────────────────
class _Segment {
  final String text;
  final bool isHeader;
  const _Segment({required this.text, required this.isHeader});
}

// ─────────────────────────────────────────────────────────────────────────────
//  SURAH INLINE HEADER (shown when surah changes inside the juz)
// ─────────────────────────────────────────────────────────────────────────────
class _SurahInlineHeader extends StatelessWidget {
  final String name;
  const _SurahInlineHeader({required this.name});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          _DecorativeDivider(),
          const SizedBox(height: 12),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Uthmanic',
              fontSize: 24,
              color: Color(0xFF2C5F4A),
              height: 1.6,
            ),
          ),
          const SizedBox(height: 12),
          _DecorativeDivider(),
          const SizedBox(height: 4),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  SHARED WIDGETS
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