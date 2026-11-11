import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/models/surahmodel.dart';
import 'package:rihla/data/servives/quran_service.dart';
import 'package:rihla/features/islamic/models/quran_audio_model.dart';
import 'package:rihla/features/islamic/models/reciter_model.dart';
import 'package:rihla/features/islamic/services/quran_audio_service.dart';
import 'package:rihla/features/islamic/widgets/reciter_card_widget.dart';

class QuranAudioPlayerScreen extends StatefulWidget {
  final Surah surah;

  const QuranAudioPlayerScreen({super.key, required this.surah});

  @override
  State<QuranAudioPlayerScreen> createState() => _QuranAudioPlayerScreenState();
}

class _QuranAudioPlayerScreenState extends State<QuranAudioPlayerScreen> {
  late final QuranAudioService _audioService;
  List<Surah> _allSurahs = [];

  @override
  void initState() {
    super.initState();
    _audioService = QuranAudioService();
    _audioService.addListener(_onAudioStateChanged);

    _loadSurahs();

    // Auto-play if selecting a new Surah
    if (_audioService.state.currentSurah?.number != widget.surah.number) {
      _audioService.playSurah(surah: widget.surah);
    }
  }

  Future<void> _loadSurahs() async {
    try {
      final list = await QuranService.fetchSurahs();
      if (mounted) setState(() => _allSurahs = list);
    } catch (_) {}
  }

  @override
  void dispose() {
    _audioService.removeListener(_onAudioStateChanged);
    super.dispose();
  }

  void _onAudioStateChanged() {
    if (mounted) setState(() {});
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _showReciterSelectionSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final currentReciterId = _audioService.state.currentReciter?.id;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8E2D9),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'اختر القارئ (Reciter)',
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1C5340),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 380,
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  itemCount: QuranAudioService.availableReciters.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final reciter = QuranAudioService.availableReciters[index];
                    final isSelected = reciter.id == currentReciterId;
                    return ReciterCardWidget(
                      reciter: reciter,
                      isSelected: isSelected,
                      onTap: () {
                        Navigator.pop(ctx);
                        _audioService.selectReciter(reciter);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSpeedPicker() {
    final speeds = [0.75, 1.0, 1.25, 1.5, 2.0];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'سرعة التلاوة (Playback Speed)',
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: speeds.map((s) {
            final isSelected = _audioService.state.playbackSpeed == s;
            return ListTile(
              title: Text('${s}x',
                  style: GoogleFonts.lato(fontWeight: FontWeight.w700)),
              trailing: isSelected
                  ? const Icon(Icons.check_rounded, color: Color(0xFF2A9D72))
                  : null,
              onTap: () {
                Navigator.pop(ctx);
                _audioService.setPlaybackSpeed(s);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = _audioService.state;
    final activeSurah = state.currentSurah ?? widget.surah;
    final reciter = state.currentReciter ?? QuranAudioService.availableReciters.first;

    return Scaffold(
      backgroundColor: const Color(0xFF1C5340),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded,
              color: Colors.white, size: 30),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'مشغل القرآن الكريم',
          style: GoogleFonts.amiri(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.speed_rounded, color: Color(0xFFC8974A)),
            tooltip: 'سرعة التلاوة',
            onPressed: _showSpeedPicker,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Surah Visual Disc & Calligraphy Art
              _buildArtDisc(activeSurah),

              // Surah & Reciter Details
              _buildMetaDetails(activeSurah, reciter),

              // Audio Wave / Slider
              _buildSeekSlider(state),

              // Error banner if any
              if (state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    state.errorMessage!,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.amiri(color: Colors.orangeAccent, fontSize: 13),
                  ),
                ),

              // Player Controls (Previous, Play/Pause, Next) - Task 5
              _buildPlayerControls(state),

              // Select Reciter Button - Task 6
              _buildReciterSelectorButton(reciter),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildArtDisc(Surah surah) {
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF2A9D72), Color(0xFF163A2D)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2A9D72).withOpacity(0.35),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
        border: Border.all(
          color: const Color(0xFFC8974A).withOpacity(0.5),
          width: 3,
        ),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              surah.name,
              style: GoogleFonts.amiri(
                fontSize: 36,
                fontWeight: FontWeight.w700,
                color: const Color(0xFFC8974A),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Surah ${surah.number}',
                style: GoogleFonts.lato(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetaDetails(Surah surah, ReciterModel reciter) {
    return Column(
      children: [
        Text(
          'سورة ${surah.name}',
          style: GoogleFonts.amiri(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${surah.englishName} · "${surah.englishNameTranslation}"',
          style: GoogleFonts.lato(
            fontSize: 13,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.2)),
          ),
          child: Text(
            'القارئ: ${reciter.nameArabic}',
            style: GoogleFonts.amiri(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFC8974A),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSeekSlider(QuranAudioState state) {
    final maxMs = state.duration.inMilliseconds.toDouble();
    final posMs = state.position.inMilliseconds.toDouble().clamp(0.0, maxMs > 0 ? maxMs : 1.0);

    return Column(
      children: [
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 16),
            activeTrackColor: const Color(0xFFC8974A),
            inactiveTrackColor: Colors.white.withOpacity(0.2),
            thumbColor: const Color(0xFFC8974A),
          ),
          child: Slider(
            value: posMs,
            min: 0.0,
            max: maxMs > 0 ? maxMs : 1.0,
            onChanged: (val) {
              _audioService.seek(Duration(milliseconds: val.round()));
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _formatDuration(state.position),
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
              Text(
                _formatDuration(state.duration),
                style: GoogleFonts.lato(
                  fontSize: 12,
                  color: Colors.white.withOpacity(0.7),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlayerControls(QuranAudioState state) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Previous Surah Button (Task 5)
        IconButton(
          icon: const Icon(Icons.skip_previous_rounded,
              color: Colors.white, size: 32),
          onPressed: () => _audioService.playPreviousSurah(_allSurahs),
          tooltip: 'السورة السابقة',
        ),

        // Big Play / Pause Button
        state.isLoading
            ? Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: Color(0xFFC8974A),
                  shape: BoxShape.circle,
                ),
                child: const CircularProgressIndicator(
                  strokeWidth: 3,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : GestureDetector(
                onTap: () => _audioService.togglePlayPause(),
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8974A),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFC8974A).withOpacity(0.4),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    state.isPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 40,
                  ),
                ),
              ),

        // Next Surah Button (Task 5)
        IconButton(
          icon: const Icon(Icons.skip_next_rounded,
              color: Colors.white, size: 32),
          onPressed: () => _audioService.playNextSurah(_allSurahs),
          tooltip: 'السورة التالية',
        ),
      ],
    );
  }

  Widget _buildReciterSelectorButton(ReciterModel reciter) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withOpacity(0.15),
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      ),
      icon: const Icon(Icons.record_voice_over_rounded,
          color: Color(0xFFC8974A), size: 20),
      label: Text(
        'تغيير القارئ (Change Reciter)',
        style: GoogleFonts.amiri(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      onPressed: _showReciterSelectionSheet,
    );
  }
}
