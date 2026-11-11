import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/features/islamic/screens/quran_audio_player_screen.dart';

import 'package:rihla/features/islamic/services/quran_audio_service.dart';

class MiniAudioPlayerBar extends StatefulWidget {
  const MiniAudioPlayerBar({super.key});

  @override
  State<MiniAudioPlayerBar> createState() => _MiniAudioPlayerBarState();
}

class _MiniAudioPlayerBarState extends State<MiniAudioPlayerBar> {
  late final QuranAudioService _audioService;

  @override
  void initState() {
    super.initState();
    _audioService = QuranAudioService();
    _audioService.addListener(_onAudioStateChanged);
  }

  @override
  void dispose() {
    _audioService.removeListener(_onAudioStateChanged);
    super.dispose();
  }

  void _onAudioStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = _audioService.state;
    if (state.currentSurah == null) return const SizedBox.shrink();

    final surah = state.currentSurah!;
    final reciter = state.currentReciter;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return SafeArea(
      top: false,
      bottom: true,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset > 0 ? 0 : 8),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF1C5340),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1C5340).withOpacity(0.35),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Progress bar hairline
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                child: LinearProgressIndicator(
                  value: state.progressFraction,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC8974A)),
                  minHeight: 3,
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  children: [
                    // Surah Badge / Disc
                    GestureDetector(
                      onTap: () => _openFullPlayer(context),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFC8974A).withOpacity(0.2),
                          border: Border.all(
                              color: const Color(0xFFC8974A).withOpacity(0.4)),
                        ),
                        child: Center(
                          child: Text(
                            '${surah.number}',
                            style: GoogleFonts.lato(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFC8974A),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Surah & Reciter Details
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openFullPlayer(context),
                        behavior: HitTestBehavior.opaque,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'سورة ${surah.name} · ${surah.englishName}',
                              style: GoogleFonts.amiri(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              reciter?.nameArabic ?? 'تلاوة قرآنية',
                              style: GoogleFonts.lato(
                                fontSize: 11,
                                color: Colors.white.withOpacity(0.7),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Controls: Play/Pause & Close
                    if (state.isLoading)
                      const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    else
                      IconButton(
                        icon: Icon(
                          state.isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_fill_rounded,
                          color: const Color(0xFFC8974A),
                          size: 34,
                        ),
                        onPressed: () => _audioService.togglePlayPause(),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),

                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: Colors.white.withOpacity(0.6),
                        size: 20,
                      ),
                      onPressed: () => _audioService.stop(),
                      padding: const EdgeInsets.all(6),
                      constraints: const BoxConstraints(),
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

  void _openFullPlayer(BuildContext context) {
    final surah = _audioService.state.currentSurah;
    if (surah == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuranAudioPlayerScreen(surah: surah),
      ),
    );
  }
}
