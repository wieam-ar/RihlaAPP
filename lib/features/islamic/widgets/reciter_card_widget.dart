import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/features/islamic/models/reciter_model.dart';

class ReciterCardWidget extends StatelessWidget {
  final ReciterModel reciter;
  final bool isSelected;
  final VoidCallback onTap;

  const ReciterCardWidget({
    super.key,
    required this.reciter,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF2A9D72).withOpacity(0.08)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF2A9D72)
                : const Color(0xFFE8E2D9),
            width: isSelected ? 1.8 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF2A9D72).withOpacity(0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : [],
        ),
        child: Row(
          children: [
            // Reciter Icon / Avatar
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: isSelected
                      ? [const Color(0xFF1C5340), const Color(0xFF2A9D72)]
                      : [const Color(0xFFC8974A), const Color(0xFF9E722C)],
                ),
              ),
              child: const Center(
                child: Icon(
                  Icons.record_voice_over_rounded,
                  color: Colors.white,
                  size: 20,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Names & Rewayah
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        reciter.nameArabic,
                        style: GoogleFonts.amiri(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1A1A1A),
                        ),
                      ),
                      if (reciter.isPopular) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC8974A).withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'مميز',
                            style: GoogleFonts.lato(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: const Color(0xFFC8974A),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${reciter.nameEnglish}  ·  ${reciter.rewayah}',
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      color: const Color(0xFF7A9E92),
                    ),
                  ),
                ],
              ),
            ),

            // Radio / Selection Indicator
            Icon(
              isSelected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isSelected
                  ? const Color(0xFF2A9D72)
                  : const Color(0xFF9DB5AF),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
