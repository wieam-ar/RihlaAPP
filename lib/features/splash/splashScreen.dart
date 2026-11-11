import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla/core/widgets/navigation/navigation.dart';
import 'package:rihla/features/auth/login/loginScreen.dart';
import 'package:rihla/features/onboarding/onboarding.dart';

// ════════════════════════════════════════════════════════════
//  Palette — brand emerald + ivory, two whisper-soft accents.
//  Used as light/atmosphere only, never as shapes or blobs.
// ════════════════════════════════════════════════════════════
abstract final class _T {
  static const ivory = Color(0xFFF6F5F1);
  static const emerald = Color(0xFF1F3B31);
  static const skyBlue = Color(0xFF8FAFC7);
  static const gold = Color(0xFFD9C69E);
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // One-shot arrival: icon, glass disc, aura reveal, wordmark.
  static const _entranceMs = 1600;
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _entranceMs),
  );

  // Slow, repeating ambient life: aura drift + breathing. Fully
  // decoupled from the entrance so idle time never touches the
  // entrance curves and never "restarts" visibly.
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  )..repeat();

  late final Animation<double> _iconIn =
  _window(0, 800, Curves.easeOutCubic);
  late final Animation<double> _discIn = _window(0, 880, Curves.easeOut);
  late final Animation<double> _auraIn = _window(80, 1040, Curves.easeOut);
  late final Animation<double> _wordmarkIn =
  _window(800, 1520, Curves.easeOut);

  Timer? _navTimer;
  bool _hapticFired = false;
  Timer? _hapticTimer;

  Animation<double> _window(int startMs, int endMs, Curve curve) {
    return CurvedAnimation(
      parent: _entrance,
      curve: Interval(
        (startMs / _entranceMs).clamp(0.0, 1.0),
        (endMs / _entranceMs).clamp(0.0, 1.0),
        curve: curve,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: _T.ivory,
        statusBarIconBrightness: Brightness.dark,
        systemNavigationBarColor: _T.ivory,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );
    _entrance.forward();

    _hapticTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted || _hapticFired) return;
      _hapticFired = true;
      HapticFeedback.lightImpact();
    });

    _checkOnboarding();
  }

  @override
  void dispose() {
    _hapticTimer?.cancel();
    _navTimer?.cancel();
    _entrance.dispose();
    _ambient.dispose();
    super.dispose();
  }

  Future<void> _checkOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool('seenOnboarding') ?? false;
    final currentUser = FirebaseAuth.instance.currentUser;

    _navTimer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Widget nextScreen;
      if (currentUser != null) {
        nextScreen = const MainScreen();
      } else if (seenOnboarding) {
        nextScreen = const LoginScreen();
      } else {
        nextScreen = const OnboardingScreen();
      }
      Navigator.pushReplacement(context, _softFade(nextScreen));
    });
  }

  PageRouteBuilder _softFade(Widget page) {
    return PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) => page,
      transitionsBuilder: (_, animation, __, child) {
        final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
        return FadeTransition(
          opacity: curved,
          child: Transform.scale(
            scale: 1.0 + curved.value * 0.02,
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final iconWidth = (media.size.shortestSide * 0.34).clamp(110.0, 190.0);
    final wordmarkWidth = iconWidth * (128 / 176);
    final discSize = iconWidth * 1.7;

    return Scaffold(
      backgroundColor: _T.ivory,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Ambient aura + wave wash — static gradients, gentle
          // drift only, no path noise, no blur mask filters.
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: Listenable.merge([_auraIn, _ambient]),
              builder: (context, _) {
                final opacity = _auraIn.value.clamp(0.0, 1.0);
                if (opacity <= 0.0) return const SizedBox.shrink();
                return Opacity(
                  opacity: opacity,
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _AuraPainter(drift: _ambient.value),
                  ),
                );
              },
            ),
          ),

          // ── Logo group, centered — the single hero element.
          Center(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_entrance, _ambient]),
                builder: (context, _) {
                  final breatheAmount = _entrance.value; // ramps in smoothly
                  final breathe =
                      1.0 + math.sin(_ambient.value * 2 * math.pi) *
                          0.015 * breatheAmount; // max 1.5%, never > spec's 2%
                  return _LogoGroup(
                    iconIn: _iconIn.value,
                    discIn: _discIn.value,
                    wordmarkIn: _wordmarkIn.value,
                    breathe: breathe,
                    iconWidth: iconWidth,
                    wordmarkWidth: wordmarkWidth,
                    discSize: discSize,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════
//  Ambient aura — one soft radial wash behind the logo, one
//  faint horizontal gradient band lower on screen. Both drift
//  a few pixels on a slow 6s loop. No blobs, no bezier noise.
// ════════════════════════════════════════════════════════════
class _AuraPainter extends CustomPainter {
  final double drift; // 0..1, looping
  _AuraPainter({required this.drift});

  @override
  void paint(Canvas canvas, Size size) {
    final t = drift * 2 * math.pi;
    final driftX = math.sin(t) * size.width * 0.015;
    final driftY = math.cos(t * 0.7) * size.height * 0.01;

    // Central aura behind the icon — the only "shape", a plain circle
    // filled with a radial gradient, no distortion.
    final auraCenter = Offset(
      size.width / 2 + driftX,
      size.height * 0.42 + driftY,
    );
    final auraPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          _T.emerald.withOpacity(0.10),
          _T.emerald.withOpacity(0.0),
        ],
      ).createShader(Rect.fromCircle(center: auraCenter, radius: size.width * 0.55));
    canvas.drawCircle(auraCenter, size.width * 0.55, auraPaint);

    // One low, wide gradient band near the bottom — sky blue to gold,
    // barely visible, purely atmospheric.
    final bandRect = Rect.fromLTWH(
      -size.width * 0.2 + driftX * 1.4,
      size.height * 0.72,
      size.width * 1.4,
      size.height * 0.4,
    );
    final bandPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          _T.skyBlue.withOpacity(0.05),
          _T.gold.withOpacity(0.05),
        ],
      ).createShader(bandRect);
    canvas.drawOval(bandRect, bandPaint);
  }

  @override
  bool shouldRepaint(covariant _AuraPainter oldDelegate) =>
      oldDelegate.drift != drift;
}

// ════════════════════════════════════════════════════════════
//  Icon (with a soft glass disc behind it) + wordmark. Both
//  brand assets are only ever translated / scaled / faded.
// ════════════════════════════════════════════════════════════
class _LogoGroup extends StatelessWidget {
  final double iconIn;
  final double discIn;
  final double wordmarkIn;
  final double breathe;
  final double iconWidth;
  final double wordmarkWidth;
  final double discSize;

  const _LogoGroup({
    required this.iconIn,
    required this.discIn,
    required this.wordmarkIn,
    required this.breathe,
    required this.iconWidth,
    required this.wordmarkWidth,
    required this.discSize,
  });

  @override
  Widget build(BuildContext context) {
    final iconScale = (0.92 + iconIn.clamp(0.0, 1.0) * 0.08) * breathe;
    final iconOpacity = iconIn.clamp(0.0, 1.0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: discSize,
          height: discSize,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Soft glass disc — depth without real-time blur.
              Opacity(
                opacity: discIn.clamp(0.0, 1.0) * 0.9,
                child: Container(
                  width: discSize,
                  height: discSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        Colors.white.withOpacity(0.55),
                        Colors.white.withOpacity(0.0),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.4),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _T.emerald.withOpacity(0.06),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              Opacity(
                opacity: iconOpacity,
                child: Transform.scale(
                  scale: iconScale,
                  child: Image.asset(
                    'assets/images/rihla_icon.png',
                    width: iconWidth,
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: iconWidth * 0.16),
        Opacity(
          opacity: wordmarkIn.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - wordmarkIn.clamp(0.0, 1.0)) * 8),
            child: Column(
              children: [
                Image.asset(
                  'assets/images/rihla_wordmark.png',
                  width: wordmarkWidth,
                ),
                const SizedBox(height: 8),
                Text(
                  'رِحْلَة — رفيقك الروحي واليومي',
                  style: GoogleFonts.amiri(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _T.emerald,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}