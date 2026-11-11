import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/services/adhkar_data_service.dart';
import 'package:rihla/features/islamic/services/quran_bookmarks_service.dart';
import 'package:rihla/features/islamic/widgets/adhkar_card_widget.dart';

class IslamicFavoritesScreen extends StatefulWidget {
  const IslamicFavoritesScreen({super.key});

  @override
  State<IslamicFavoritesScreen> createState() =>
      _IslamicFavoritesScreenState();
}

class _IslamicFavoritesScreenState extends State<IslamicFavoritesScreen> {
  List<DhikrItem> _favoriteAdhkar = [];
  Map<String, dynamic> _lastReadPosition = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    final favIds = await QuranBookmarksService.getFavoriteDhikrIds();
    final lastRead = await QuranBookmarksService.getLastReadPosition();

    final allAdhkar = AdhkarDataService.searchAdhkar('');
    final favList = allAdhkar.where((item) => favIds.contains(item.id)).toList();

    if (mounted) {
      setState(() {
        _favoriteAdhkar = favList;
        _lastReadPosition = lastRead;
        _isLoading = false;
      });
    }
  }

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
          'المفضلة والمحفوظات',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(child: AdaptiveBannerAdWidget()),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF2A9D72)),
              )
            : SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    _buildLastReadCard(),
                    const SizedBox(height: 24),
                    _buildSectionHeader('الأذكار المفضلة', 'Favorite Supplications'),
                    const SizedBox(height: 12),
                    _favoriteAdhkar.isEmpty
                        ? _buildEmptyState()
                        : Column(
                            children: _favoriteAdhkar
                                .map((item) => AdhkarCardWidget(
                                      item: item,
                                      onFavoriteChanged: _loadFavorites,
                                    ))
                                .toList(),
                          ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildSectionHeader(String titleArabic, String titleEnglish) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFFC8974A),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          titleArabic,
          style: GoogleFonts.amiri(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '·  $titleEnglish',
          style: GoogleFonts.lato(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF7A9E92),
          ),
        ),
      ],
    );
  }

  Widget _buildLastReadCard() {
    final surahName = _lastReadPosition['surahName'] as String? ?? 'الفاتحة';
    final surahNum = _lastReadPosition['surahNumber'] as int? ?? 1;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8E2D9)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFC8974A).withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.bookmark_rounded,
              color: Color(0xFFC8974A),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'آخر موضع قراءة في القرآن',
                  style: GoogleFonts.lato(
                    fontSize: 11.5,
                    color: const Color(0xFF7A9E92),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'سورة $surahName (السورة رقم $surahNum)',
                  style: GoogleFonts.amiri(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1C5340),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(30),
      alignment: Alignment.center,
      child: Column(
        children: [
          const Icon(Icons.favorite_border_rounded,
              size: 48, color: Color(0xFF7A9E92)),
          const SizedBox(height: 12),
          Text(
            'لا توجد أذكار مفضلة حتى الآن',
            style: GoogleFonts.amiri(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF7A9E92),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'اضغط على رمز القلب بجوار أي ذكر لإضافته إلى المفضلة',
            textAlign: TextAlign.center,
            style: GoogleFonts.lato(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}
