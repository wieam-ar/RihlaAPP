import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/services/quran_bookmarks_service.dart';

class AdhkarCardWidget extends StatefulWidget {
  final DhikrItem item;
  final VoidCallback? onFavoriteChanged;

  const AdhkarCardWidget({
    super.key,
    required this.item,
    this.onFavoriteChanged,
  });

  @override
  State<AdhkarCardWidget> createState() => _AdhkarCardWidgetState();
}

class _AdhkarCardWidgetState extends State<AdhkarCardWidget> {
  late int _count;
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _count = widget.item.currentCount;
    _isFavorite = widget.item.isFavorite;
    _checkFavoriteStatus();
  }

  Future<void> _checkFavoriteStatus() async {
    final fav = await QuranBookmarksService.isDhikrFavorite(widget.item.id);
    if (mounted) setState(() => _isFavorite = fav);
  }

  void _incrementCount() {
    HapticFeedback.lightImpact();
    setState(() {
      _count++;
      widget.item.currentCount = _count;
    });
  }

  void _resetCount() {
    setState(() {
      _count = 0;
      widget.item.currentCount = 0;
    });
  }

  Future<void> _toggleFavorite() async {
    await QuranBookmarksService.toggleFavoriteDhikr(widget.item.id);
    setState(() {
      _isFavorite = !_isFavorite;
      widget.item.isFavorite = _isFavorite;
    });
    if (widget.onFavoriteChanged != null) widget.onFavoriteChanged!();
  }

  void _copyToClipboard() {
    final textToCopy =
        '${widget.item.arabicText}\n\n[المرجع: ${widget.item.reference}]';
    Clipboard.setData(ClipboardData(text: textToCopy));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Row(
          children: [
            Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('تم نسخ الذكر بنجاح'),
          ],
        ),
        backgroundColor: const Color(0xFF2A9D72),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDone = _count >= widget.item.count;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDone
              ? const Color(0xFF2A9D72).withOpacity(0.5)
              : const Color(0xFFE8E2D9),
          width: isDone ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar (Reference + Actions)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFC8974A).withOpacity(0.12),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFFC8974A).withOpacity(0.3),
                      width: 0.8,
                    ),
                  ),
                  child: Text(
                    widget.item.reference,
                    style: GoogleFonts.lato(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF9E722C),
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: Icon(
                    _isFavorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _isFavorite
                        ? const Color(0xFFC4705F)
                        : const Color(0xFF7A9E92),
                    size: 20,
                  ),
                  onPressed: _toggleFavorite,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(
                    Icons.copy_rounded,
                    color: Color(0xFF7A9E92),
                    size: 19,
                  ),
                  onPressed: _copyToClipboard,
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(6),
                ),
              ],
            ),
          ),

          // Main Arabic Text
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                widget.item.arabicText,
                style: GoogleFonts.amiri(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1A1A1A),
                  height: 1.8,
                ),
              ),
            ),
          ),

          // Translation & Benefit (if available)
          if (widget.item.benefit.isNotEmpty ||
              widget.item.translation.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F5F2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8E2D9)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.item.benefit.isNotEmpty)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.stars_rounded,
                              size: 15, color: Color(0xFFC8974A)),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.item.benefit,
                              style: GoogleFonts.lato(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: const Color(0xFF2C5F4A),
                              ),
                            ),
                          ),
                        ],
                      ),
                    if (widget.item.benefit.isNotEmpty &&
                        widget.item.translation.isNotEmpty)
                      const SizedBox(height: 6),
                    if (widget.item.translation.isNotEmpty)
                      Text(
                        widget.item.translation,
                        style: GoogleFonts.lato(
                          fontSize: 12,
                          color: const Color(0xFF5A6B65),
                          height: 1.35,
                        ),
                      ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 8),

          // Interactive Counter Footer Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: _incrementCount,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDone
                              ? [
                                  const Color(0xFF2A9D72),
                                  const Color(0xFF1C5340)
                                ]
                              : [
                                  const Color(0xFF2D6A4F),
                                  const Color(0xFF2D6A4F)
                                ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2A9D72).withOpacity(0.25),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            isDone
                                ? Icons.check_circle_rounded
                                : Icons.touch_app_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isDone
                                ? 'تم التكرار ($_count / ${widget.item.count})'
                                : 'تكرار  $_count / ${widget.item.count}',
                            style: GoogleFonts.lato(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_count > 0) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh_rounded,
                        color: Color(0xFF7A9E92), size: 20),
                    onPressed: _resetCount,
                    tooltip: 'إعادة ضبط التكرار',
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
