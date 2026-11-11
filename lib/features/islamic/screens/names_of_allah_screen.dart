import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/data/servives/ads_service.dart';
import 'package:rihla/features/islamic/services/names_of_allah_service.dart';

class NamesOfAllahScreen extends StatelessWidget {
  const NamesOfAllahScreen({super.key});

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
          'أسماء الله الحسنى',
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
            // Header Info
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFF1C5340),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF1C5340).withOpacity(0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8974A).withOpacity(0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.stars_rounded,
                      color: Color(0xFFC8974A),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '«وللَّهِ الأَسْمَاءُ الْحُسْنَى فَادْعُوهُ بِهَا»',
                          style: GoogleFonts.amiri(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'إنّ لله تسعة وتسعين اسماً من أحصاها دخل الجنة',
                          style: GoogleFonts.lato(
                            fontSize: 11,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Grid of 99 Names
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                physics: const BouncingScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.25,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: NamesOfAllahService.names.length,
                itemBuilder: (context, index) {
                  final item = NamesOfAllahService.names[index];
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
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
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.name,
                          style: GoogleFonts.amiri(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF1C5340),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.meaning,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lato(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFFC8974A),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.explanation,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.lato(
                            fontSize: 10,
                            color: const Color(0xFF7A9E92),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
