import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/islamic/models/dhikr_model.dart';
import 'package:rihla/features/islamic/screens/adhkar_detail_screen.dart';
import 'package:rihla/features/islamic/services/adhkar_data_service.dart';
import 'package:rihla/features/islamic/widgets/adhkar_card_widget.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key});

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<DhikrItem> _searchResults = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchChanged);
    AdhkarDataService.checkAndPerformDailyAdhkarReset().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    final q = _searchController.text.trim();
    if (q.isNotEmpty) {
      setState(() {
        _isSearching = true;
        _searchResults = AdhkarDataService.searchAdhkar(q);
      });
    } else {
      setState(() {
        _isSearching = false;
        _searchResults = [];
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
          'الأذكار والأدعية',
          style: GoogleFonts.amiri(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF1C5340),
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(child: AdaptiveBannerAdWidget()),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar
            _buildSearchBar(),
            const SizedBox(height: 12),

            // Main Content: Search Results OR Category Grid
            Expanded(
              child: _isSearching
                  ? _buildSearchResultsList()
                  : _buildCategoriesGrid(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE8E2D9)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _searchController,
          style: GoogleFonts.lato(fontSize: 14, color: const Color(0xFF1A1A1A)),
          decoration: InputDecoration(
            hintText: 'ابحث في الأذكار والأدعية والفضائل…',
            hintStyle: GoogleFonts.amiri(
              fontSize: 14,
              color: const Color(0xFF7A9E92),
            ),
            prefixIcon: const Icon(Icons.search_rounded,
                color: Color(0xFF7A9E92), size: 20),
            suffixIcon: _searchController.text.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: Color(0xFF7A9E92), size: 18),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoriesGrid() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      physics: const BouncingScrollPhysics(),
      itemCount: AdhkarDataService.categories.length,
      itemBuilder: (context, index) {
        final category = AdhkarDataService.categories[index];
        return _CategoryCard(
          category: category,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AdhkarDetailScreen(category: category),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchResultsList() {
    if (_searchResults.isEmpty) {
      return Center(
        child: Text(
          'لم يتم العثور على أذكار مطابقة لنتائج البحث',
          style: GoogleFonts.amiri(
            fontSize: 16,
            color: const Color(0xFF7A9E92),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      physics: const BouncingScrollPhysics(),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        return AdhkarCardWidget(item: _searchResults[index]);
      },
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final DhikrCategory category;
  final VoidCallback onTap;

  const _CategoryCard({required this.category, required this.onTap});

  static const Map<String, IconData> _categoryIcons = {
    'wb_sunny_rounded': Icons.wb_sunny_rounded,
    'nights_stay_rounded': Icons.nights_stay_rounded,
    'mosque_rounded': Icons.mosque_rounded,
    'bedtime_rounded': Icons.bedtime_rounded,
    'wb_twilight_rounded': Icons.wb_twilight_rounded,
    'home_rounded': Icons.home_rounded,
    'account_balance_rounded': Icons.account_balance_rounded,
    'menu_book_rounded': Icons.menu_book_rounded,
    'auto_stories_rounded': Icons.auto_stories_rounded,
    'repeat_rounded': Icons.repeat_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final iconData = _categoryIcons[category.iconName] ?? Icons.stars_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE8E2D9)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFF1C5340).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconData, color: const Color(0xFF1C5340), size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          category.titleArabic,
                          style: GoogleFonts.amiri(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1A1A1A),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC8974A).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${category.totalItems} أذكار',
                            style: GoogleFonts.amiri(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFC8974A),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      category.titleEnglish,
                      style: GoogleFonts.lato(
                        fontSize: 11.5,
                        color: const Color(0xFF7A9E92),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: Color(0xFF7A9E92),
                size: 14,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
