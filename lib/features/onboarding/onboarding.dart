import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rihla/features/auth/login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class _T {
  static const emerald = Color(0xFF2E6F57);
  static const ivory = Color(0xFFF6F5F1);
}

class _OnbPage {
  final String image;
  final String title;
  final String description;
  const _OnbPage(this.image, this.title, this.description);
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int currentIndex = 0;

  final List<_OnbPage> pages = const [
    _OnbPage(
      "assets/images/onb1.png",
      "Plan your journey",
      "Discover destinations tailored to you, with everything organized in one calm place.",
    ),
    _OnbPage(
      "assets/images/onb2.png",
      "Travel with ease",
      "From booking to boarding, every step is simple, fast, and stress-free.",
    ),
    _OnbPage(
      "assets/images/onb3.png",
      "Make it yours",
      "Personalize every trip and keep track of the moments that matter.",
    ),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isLast => currentIndex == pages.length - 1;

  void _onCta() async {
    if (!_isLast) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
    if (!mounted) return;
    Navigator.pushReplacement(context, _fadeRoute(const LoginScreen()));
  }

  void _skip() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('seenOnboarding', true);
    if (!mounted) return;
    Navigator.pushReplacement(context, _fadeRoute(const LoginScreen()));
  }

  PageRouteBuilder _fadeRoute(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 400),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    // AnnotatedRegion re-applies every frame — unlike a one-off
    // SystemChrome.setSystemUIOverlayStyle call, it survives Android's
    // edge-to-edge re-styling. Icons stay white since the photos are
    // dark; the top/bottom scrims below keep them legible either way.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: _T.ivory,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // ── Full-bleed images with a subtle parallax scale as
            // the user swipes between them.
            PageView.builder(
              controller: _controller,
              itemCount: pages.length,
              onPageChanged: (i) => setState(() => currentIndex = i),
              itemBuilder: (context, index) {
                return AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) {
                    double page = index.toDouble();
                    if (_controller.hasClients &&
                        _controller.position.haveDimensions) {
                      page = _controller.page ?? currentIndex.toDouble();
                    }
                    final distance = (page - index).abs().clamp(0.0, 1.0);
                    final scale = 1.0 - distance * 0.06;
                    final fade = 1.0 - distance * 0.35; // gentle cross-fade
                    return Opacity(
                      opacity: fade,
                      child: Transform.scale(scale: scale, child: child),
                    );
                  },
                  child: Image.asset(pages[index].image, fit: BoxFit.cover),
                );
              },
            ),

            // ── Bottom gradient fade — replaces the flat black overlay,
            // dark enough at the very edge to keep the (white) system
            // gesture-bar icons legible no matter what the photo behind
            // them looks like.
            const _BottomGradient(),

            // ── Faint top scrim — same purpose for the status bar row.
            const _TopScrim(),

            // ── Skip — top right, hidden on the final (conversion) page.
            SafeArea(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 250),
                opacity: _isLast ? 0 : 1,
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: TextButton(
                      onPressed: _isLast ? null : _skip,
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Colors.black.withOpacity(0.18),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: const Text("Skip"),
                    ),
                  ),
                ),
              ),
            ),

            // ── Floating glass card: title, description, indicators, CTA.
            Positioned(
              left: 16,
              right: 16,
              bottom: 32,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.25),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            pages[currentIndex].title,
                            key: ValueKey('title_$currentIndex'),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          child: Text(
                            pages[currentIndex].description,
                            key: ValueKey('desc_$currentIndex'),
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          children: [
                            _PillIndicators(
                              count: pages.length,
                              activeIndex: currentIndex,
                            ),
                            const Spacer(),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _CtaButton(
                          label: _isLast ? "Get Started" : "Continue",
                          onTap: _onCta,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomGradient extends StatelessWidget {
  const _BottomGradient();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0.0, 0.45, 0.85, 1.0],
            colors: [
              Colors.transparent,
              Colors.black.withOpacity(0.05),
              Colors.black.withOpacity(0.55),
              Colors.black.withOpacity(0.72), // keeps gesture-bar icons legible
            ],
          ),
        ),
      ),
    );
  }
}

class _TopScrim extends StatelessWidget {
  const _TopScrim();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          height: MediaQuery.of(context).padding.top + 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withOpacity(0.28),
                Colors.transparent,
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Fluid pill indicator: width + color animate together, one
// AnimatedContainer per dot — reads as a single fluid pill.
class _PillIndicators extends StatelessWidget {
  final int count;
  final int activeIndex;
  const _PillIndicators({required this.count, required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(count, (i) {
        final active = i == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.only(right: 6),
          width: active ? 24 : 8,
          height: 8,
          decoration: BoxDecoration(
            color: active ? _T.emerald : Colors.white.withOpacity(0.4),
            borderRadius: BorderRadius.circular(4),
          ),
        );
      }),
    );
  }
}

// ── CTA with a soft tap-scale micro-interaction (built-in
// AnimatedScale — no custom AnimationController needed).
class _CtaButton extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _CtaButton({required this.label, required this.onTap});

  @override
  State<_CtaButton> createState() => _CtaButtonState();
}

class _CtaButtonState extends State<_CtaButton> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.97),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: double.infinity,
          child: Material(
            color: _T.emerald,
            borderRadius: BorderRadius.circular(24),
            child: InkWell(
              borderRadius: BorderRadius.circular(24),
              onTap: widget.onTap,
              splashColor: Colors.white24,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text(
                    widget.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}