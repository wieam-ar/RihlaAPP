import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla_app/data/models/surahmodel.dart';

class SurahCard extends StatefulWidget {
  final Surah surah;
  final int index;
  final VoidCallback onTap;

  const SurahCard({
    super.key,
    required this.surah,
    required this.index,
    required this.onTap,
  });

  @override
  State<SurahCard> createState() => _SurahCardState();
}

class _SurahCardState extends State<SurahCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slide;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );

    final delay = (widget.index * 40).clamp(0, 600);
    _opacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOut),
    );
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: GestureDetector(
          onTapDown: (_) => setState(() => _isHovered = true),
          onTapUp: (_) {
            setState(() => _isHovered = false);
            widget.onTap();
          },
          onTapCancel: () => setState(() => _isHovered = false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isHovered
                    ? const Color(0xFF3D7A6B)
                    : Colors.transparent,
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isHovered
                      ? const Color(0xFF3D7A6B).withOpacity(0.15)
                      : Colors.black.withOpacity(0.05),
                  blurRadius: _isHovered ? 14 : 4,
                  offset: Offset(0, _isHovered ? 4 : 1),
                ),
              ],
            ),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  // Number badge
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: const Color(0xFFC8974A), width: 1.5),
                    ),
                    child: Center(
                      child: Text(
                        '${widget.surah.number}',
                        style: GoogleFonts.lato(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFC8974A),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 14),

                  // Name + meta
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
                                  color: const Color(0xFF1A1A1A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 6),
                            _RevelationBadge(
                                type: widget.surah.revelationType),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.surah.englishNameTranslation} · ${widget.surah.numberOfAyahs} Ayahs',
                          style: GoogleFonts.lato(
                            fontSize: 11.5,
                            color: const Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Arabic name
                  Text(
                    widget.surah.name,
                    style: GoogleFonts.amiri(
                      fontSize: 18,
                      color: const Color(0xFF3D7A6B),
                    ),
                  ),

                  const SizedBox(width: 10),

                  // Arrow
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _isHovered
                          ? const Color(0xFF3D7A6B)
                          : const Color(0xFFE8F4F1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right,
                      size: 16,
                      color:
                          _isHovered ? Colors.white : const Color(0xFF3D7A6B),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevelationBadge extends StatelessWidget {
  final String type;
  const _RevelationBadge({required this.type});

  @override
  Widget build(BuildContext context) {
    final isMeccan = type.toLowerCase() == 'meccan';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
      decoration: BoxDecoration(
        color: isMeccan
            ? const Color(0xFFFFF3CD)
            : const Color(0xFFD1E7DD),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        type,
        style: GoogleFonts.lato(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: isMeccan
              ? const Color(0xFF856404)
              : const Color(0xFF0F5132),
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}