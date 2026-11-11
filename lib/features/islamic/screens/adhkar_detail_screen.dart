import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/services/adhkar_data_service.dart';
import 'package:rihla/features/islamic/widgets/adhkar_card_widget.dart';

class AdhkarDetailScreen extends StatefulWidget {
  final DhikrCategory category;

  const AdhkarDetailScreen({super.key, required this.category});

  @override
  State<AdhkarDetailScreen> createState() => _AdhkarDetailScreenState();
}

class _AdhkarDetailScreenState extends State<AdhkarDetailScreen> {
  late List<DhikrItem> _items;
  bool _isReadingMode = false;

  @override
  void initState() {
    super.initState();
    _items = AdhkarDataService.getAdhkarByCategory(widget.category.id);
  }

  int get _completedCount => _items.where((i) => i.isCompleted).length;
  double get _progress =>
      _items.isEmpty ? 0.0 : _completedCount / _items.length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F6F0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Color(0xFF1C5340)),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.category.titleArabic,
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(
              _isReadingMode
                  ? Icons.menu_book_rounded
                  : Icons.auto_stories_outlined,
              color: const Color(0xFFC8974A),
            ),
            tooltip: 'وضع القراءة الفائقة',
            onPressed: () =>
                setState(() => _isReadingMode = !_isReadingMode),
          ),
        ],
      ),
      bottomNavigationBar: const SafeArea(child: AdaptiveBannerAdWidget()),
      body: SafeArea(
        child: Column(
          children: [
            // Category Header Progress Bar
            _buildProgressBar(),
            const SizedBox(height: 12),

            // Adhkar List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                physics: const BouncingScrollPhysics(),
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  return AdhkarCardWidget(
                    item: _items[index],
                    onFavoriteChanged: () => setState(() {}),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E2D9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'تقدم إتمام الأذكار',
                  style: GoogleFonts.amiri(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1C5340),
                  ),
                ),
                Text(
                  '$_completedCount / ${_items.length}',
                  style: GoogleFonts.lato(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: const Color(0xFFC8974A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: _progress,
                minHeight: 6,
                backgroundColor: const Color(0xFF2A9D72).withOpacity(0.12),
                valueColor: const AlwaysStoppedAnimation<Color>(
                  Color(0xFF2A9D72),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
