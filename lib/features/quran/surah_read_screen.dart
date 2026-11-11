import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/models/surahmodel.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/data/servives/quran_service.dart';
import 'package:rihla/features/islamic/screens/quran_audio_player_screen.dart';
import 'package:rihla/features/islamic/services/quran_bookmarks_service.dart';
import 'package:rihla/features/islamic/widgets/mini_audio_player_bar.dart';

class SurahReadScreen extends StatefulWidget {
  final Surah surah;
  const SurahReadScreen({super.key, required this.surah});

  @override
  State<SurahReadScreen> createState() => _SurahReadScreenState();
}

class _SurahReadScreenState extends State<SurahReadScreen>
    with SingleTickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  String? _error;
  List<dynamic> _ayahs = [];
  double _fontSize = 26;

  // Auto-scroll variables (Task 9)
  Timer? _autoScrollTimer;
  bool _isAutoScrolling = false;
  double _autoScrollSpeed = 1.0; // 0.5, 1.0, 2.0, 3.0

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

    // Restore saved scroll position (Task 3)
    _restoreSavedProgress();

    // Listen to scroll to persist progress
    _scrollController.addListener(_onScrollChanged);

    // Save reading bookmark
    QuranBookmarksService.saveLastReadPosition(
      surahNumber: widget.surah.number,
      surahName: widget.surah.name,
    );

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
    _autoScrollTimer?.cancel();
    _scrollController.removeListener(_onScrollChanged);
    _scrollController.dispose();
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _restoreSavedProgress() async {
    final savedOffset =
        await QuranBookmarksService.getSurahScrollOffset(widget.surah.number);
    final savedSpeed = await QuranBookmarksService.getAutoScrollSpeed();

    if (mounted) {
      setState(() => _autoScrollSpeed = savedSpeed);
      if (savedOffset > 0 && _scrollController.hasClients) {
        _scrollController.jumpTo(savedOffset);
      }
    }
  }

  void _onScrollChanged() {
    if (_scrollController.hasClients) {
      QuranBookmarksService.saveSurahScrollOffset(
        widget.surah.number,
        _scrollController.offset,
      );
    }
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

      // Jump to saved position after ayahs load
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        final savedOffset = await QuranBookmarksService.getSurahScrollOffset(
            widget.surah.number);
        if (savedOffset > 0 &&
            _scrollController.hasClients &&
            savedOffset <= _scrollController.position.maxScrollExtent) {
          _scrollController.jumpTo(savedOffset);
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Failed to load surah.';
        _isLoading = false;
      });
    }
  }

  // ── AUTO-SCROLL CONTROL (Task 9) ─────────────────────────────────────────
  void _toggleAutoScroll() {
    if (_isAutoScrolling) {
      _stopAutoScroll();
    } else {
      _startAutoScroll();
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    setState(() => _isAutoScrolling = true);

    const interval = Duration(milliseconds: 50);
    // pixels per step proportional to speed factor
    final step = 1.2 * _autoScrollSpeed;

    _autoScrollTimer = Timer.periodic(interval, (timer) {
      if (!_scrollController.hasClients) return;
      final maxExtent = _scrollController.position.maxScrollExtent;
      final current = _scrollController.offset;

      if (current >= maxExtent) {
        _stopAutoScroll();
      } else {
        _scrollController.jumpTo((current + step).clamp(0.0, maxExtent));
      }
    });
  }

  void _stopAutoScroll() {
    _autoScrollTimer?.cancel();
    if (mounted) setState(() => _isAutoScrolling = false);
  }

  void _showSpeedPicker() {
    final speeds = [0.5, 1.0, 2.0, 3.0];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'سرعة التمرير التلقائي (Auto-Scroll Speed)',
          style: GoogleFonts.amiri(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: speeds.map((s) {
            final isSel = _autoScrollSpeed == s;
            return ListTile(
              title: Text('${s}x', style: GoogleFonts.lato(fontWeight: FontWeight.w700)),
              trailing: isSel ? const Icon(Icons.check_rounded, color: Color(0xFF2A9D72)) : null,
              onTap: () async {
                Navigator.pop(ctx);
                setState(() => _autoScrollSpeed = s);
                await QuranBookmarksService.saveAutoScrollSpeed(s);
                if (_isAutoScrolling) {
                  _startAutoScroll(); // restart with new speed
                }
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  String _toArabicDigits(int number) {
    const english = ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'];
    const arabic  = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String str = number.toString();
    for (int i = 0; i < english.length; i++) {
      str = str.replaceAll(english[i], arabic[i]);
    }
    return str;
  }

  String _buildFlowingText() {
    final buffer = StringBuffer();
    for (final ayah in _ayahs) {
      final text = ayah['text'] as String;
      final number = ayah['numberInSurah'] as int;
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
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                _buildTopBar(),
                _buildSurahHeader(),
                Expanded(child: _buildBody()),
              ],
            ),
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
          // Auto-scroll Speed setting & toggle (Task 9)
          _CircleBtn(
            icon: _isAutoScrolling
                ? Icons.pause_circle_filled_rounded
                : Icons.arrow_downward_rounded,
            color: _isAutoScrolling ? const Color(0xFF2A9D72) : const Color(0xFF4A4A4A),
            onTap: _toggleAutoScroll,
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: Icons.speed_rounded,
            onTap: _showSpeedPicker,
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: Icons.play_arrow_rounded,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => QuranAudioPlayerScreen(surah: widget.surah),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: Icons.bookmark_add_rounded,
            color: const Color(0xFFC4705F),
            onTap: () async {
              final offset = _scrollController.hasClients ? _scrollController.offset : 0.0;
              await QuranBookmarksService.saveSurahScrollOffset(widget.surah.number, offset);
              await QuranBookmarksService.saveLastReadPosition(
                surahNumber: widget.surah.number,
                surahName: widget.surah.name,
              );
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'تم وضع علامة التوقف الحمراء عند موضع قراءتك 🔴',
                      style: GoogleFonts.amiri(fontWeight: FontWeight.w700),
                    ),
                    backgroundColor: const Color(0xFFC4705F),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                );
              }
            },
          ),
          const SizedBox(width: 6),
          _CircleBtn(
            icon: Icons.text_increase_rounded,
            onTap: () =>
                setState(() => _fontSize = (_fontSize + 2).clamp(18, 42)),
          ),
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
          const SizedBox(height: 8),

          // Red bookmark position indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFC4705F).withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFC4705F).withOpacity(0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.bookmark_rounded, color: Color(0xFFC4705F), size: 16),
                const SizedBox(width: 6),
                Text(
                  'موضع التوقف عند القراءة محدد باللون الأحمر 🔴',
                  style: GoogleFonts.amiri(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFFC4705F),
                  ),
                ),
              ],
            ),
          ),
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
            const SizedBox(
              width: 34, height: 34,
              child: CircularProgressIndicator(
                color: Color(0xFF2C5F4A),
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

  Widget _buildMushafPage() {
    return SingleChildScrollView(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 100),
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
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Icon(Icons.star_rounded,
              size: 11, color: Color(0xFFC8974A)),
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
  final Color? color;
  final VoidCallback onTap;
  const _CircleBtn({required this.icon, required this.onTap, this.color});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38, height: 38,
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
        child: Icon(icon, size: 16, color: color ?? const Color(0xFF4A4A4A)),
      ),
    );
  }
}
