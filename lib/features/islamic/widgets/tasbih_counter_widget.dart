import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class TasbihCounterWidget extends StatefulWidget {
  final int count;
  final int target;
  final String dhikrText;
  final String transliteration;
  final VoidCallback onTapCount;

  const TasbihCounterWidget({
    super.key,
    required this.count,
    required this.target,
    required this.dhikrText,
    required this.transliteration,
    required this.onTapCount,
  });

  @override
  State<TasbihCounterWidget> createState() => _TasbihCounterWidgetState();
}

class _TasbihCounterWidgetState extends State<TasbihCounterWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 140),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.94).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _handleTap() {
    HapticFeedback.lightImpact();
    _pulseCtrl.forward().then((_) => _pulseCtrl.reverse());
    widget.onTapCount();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.target > 0
        ? (widget.count / widget.target).clamp(0.0, 1.0)
        : 0.0;
    final isCompleted = widget.count >= widget.target && widget.target > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Display selected Dhikr text
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              Text(
                widget.dhikrText,
                textAlign: TextAlign.center,
                style: GoogleFonts.amiri(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1C5340),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.transliteration,
                textAlign: TextAlign.center,
                style: GoogleFonts.lato(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFFC8974A),
                  letterSpacing: 0.4,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // Radial interactive bead counter
        GestureDetector(
          onTap: _handleTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedBuilder(
            animation: _scaleAnim,
            builder: (context, child) {
              return Transform.scale(
                scale: _scaleAnim.value,
                child: SizedBox(
                  width: 250,
                  height: 250,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Radial beads background
                      CustomPaint(
                        size: const Size(250, 250),
                        painter: _BeadsRingPainter(
                          progress: progress,
                          isCompleted: isCompleted,
                        ),
                      ),

                      // Outer Gold Progress Ring
                      SizedBox(
                        width: 200,
                        height: 200,
                        child: CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 8,
                          backgroundColor:
                              const Color(0xFF2A9D72).withOpacity(0.12),
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isCompleted
                                ? const Color(0xFFC8974A)
                                : const Color(0xFF2A9D72),
                          ),
                        ),
                      ),

                      // Central Counter Circle
                      Container(
                        width: 176,
                        height: 176,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: isCompleted
                                ? [
                                    const Color(0xFFC8974A),
                                    const Color(0xFF9E722C)
                                  ]
                                : [
                                    const Color(0xFF1C5340),
                                    const Color(0xFF2A9D72)
                                  ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isCompleted
                                  ? const Color(0xFFC8974A).withOpacity(0.35)
                                  : const Color(0xFF2A9D72).withOpacity(0.35),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${widget.count}',
                              style: GoogleFonts.lato(
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                                height: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '/ ${widget.target}',
                                style: GoogleFonts.lato(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isCompleted ? 'كتمل ✓' : 'TAP TO COUNT',
                              style: GoogleFonts.lato(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: isCompleted
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.65),
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BeadsRingPainter extends CustomPainter {
  final double progress;
  final bool isCompleted;

  _BeadsRingPainter({required this.progress, required this.isCompleted});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const totalBeads = 33;
    final activeBeadsCount = (progress * totalBeads).round();

    final beadPaintInactive = Paint()
      ..color = const Color(0xFFC8974A).withOpacity(0.25)
      ..style = PaintingStyle.fill;

    final beadPaintActive = Paint()
      ..color = isCompleted ? const Color(0xFFC8974A) : const Color(0xFF2A9D72)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < totalBeads; i++) {
      final angle = (2 * math.pi / totalBeads) * i - (math.pi / 2);
      final bx = center.dx + radius * math.cos(angle);
      final by = center.dy + radius * math.sin(angle);

      final isActive = i < activeBeadsCount;
      canvas.drawCircle(
        Offset(bx, by),
        isActive ? 4.5 : 3.0,
        isActive ? beadPaintActive : beadPaintInactive,
      );
    }
  }

  @override
  bool shouldRepaint(_BeadsRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isCompleted != isCompleted;
  }
}
