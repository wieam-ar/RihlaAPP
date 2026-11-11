import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:rihla/core/widgets/navigation/navigation.dart';
import 'package:rihla/features/auth/register/registerScreen.dart';

// ─────────────────────────────────────────────
// Design tokens — same glass language as the onboarding flow:
// full-bleed photo, frosted card, emerald accent on ivory/white.
// ─────────────────────────────────────────────
abstract final class _T {
  static const emerald = Color(0xFF2E6F57);
  static const emeraldLight = Color(0xFF7FD4AE); // accents on dark glass
  static const ivory = Color(0xFFF6F5F1);
  static const danger = Color(0xFFE8998C);

  static const curve = Curves.easeOutCubic;
}

// Reuses the onboarding artwork so the transition from onboarding
// into auth feels continuous. Swap for a dedicated asset if desired.
const _kAuthBackground = "assets/images/onb2.png";

// Persisted credential keys
const _kSavedEmailKey = "saved_email";
const _kSavedPasswordKey = "saved_password";
const _kRememberMeKey = "remember_me";

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;

  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));

    _entranceController.forward();
    _emailFocus.addListener(() => setState(() {}));
    _passwordFocus.addListener(() => setState(() {}));

    _loadSavedCredentials();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    emailController.dispose();
    passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _loadSavedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remembered = prefs.getBool(_kRememberMeKey) ?? false;
    if (!remembered) return;

    final savedEmail = prefs.getString(_kSavedEmailKey) ?? "";
    final savedPassword = prefs.getString(_kSavedPasswordKey) ?? "";

    if (!mounted) return;
    setState(() {
      _rememberMe = true;
      emailController.text = savedEmail;
      passwordController.text = savedPassword;
    });
  }

  Future<void> _persistCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setString(_kSavedEmailKey, emailController.text.trim());
      await prefs.setString(
          _kSavedPasswordKey, passwordController.text.trim());
      await prefs.setBool(_kRememberMeKey, true);
    } else {
      await prefs.remove(_kSavedEmailKey);
      await prefs.remove(_kSavedPasswordKey);
      await prefs.setBool(_kRememberMeKey, false);
    }
  }

  Future<void> login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      await _persistCredentials();
      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      String message;
      switch (e.code) {
        case 'user-not-found':
          message = "لم يتم العثور على حساب بهذا البريد الإلكتروني.";
          break;
        case 'wrong-password':
          message = "كلمة المرور غير صحيحة.";
          break;
        case 'invalid-email':
          message = "البريد الإلكتروني غير صالحة صيغته.";
          break;
        default:
          message = "فشل تسجيل الدخول. يرجى إعادة المحاولة.";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("حدث خطأ غير متوقع.")),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Same AnnotatedRegion approach as onboarding: keeps status-bar
    // and gesture-bar icons white and legible over the photo, and
    // re-applies every frame so Android's edge-to-edge styling can't
    // stomp on it.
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
            // ── Full-bleed blurred background photo.
            ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Image.asset(
                _kAuthBackground,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF13312A), _T.emerald],
                    ),
                  ),
                ),
              ),
            ),

            // ── Scrims for legibility, identical logic to onboarding.
            const _BottomGradient(),
            const _TopScrim(),

            // ── Scrollable glass content.
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Logo in a soft glass ring.
                          Container(
                            width: 64,
                            height: 64,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withOpacity(0.14),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.28),
                                width: 1,
                              ),
                            ),
                            child: Image.asset(
                              "assets/images/ic_launcher.png",
                              width: 32,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.travel_explore_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          Text(
                            "مرحباً بك مجدداً",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.6,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "سجّل دخولك لمتابعة رحلتك العبادية واليومية",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 15,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 28),

                          // ── Frosted glass card — same recipe as the
                          // onboarding CTA card: ClipRRect + BackdropFilter.
                          ClipRRect(
                            borderRadius: BorderRadius.circular(28),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.fromLTRB(
                                    22, 26, 22, 22),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.14),
                                  borderRadius: BorderRadius.circular(28),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.25),
                                    width: 1,
                                  ),
                                ),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      _buildField(
                                        controller: emailController,
                                        focusNode: _emailFocus,
                                        label: "البريد الإلكتروني",
                                        icon: Icons.mail_outline_rounded,
                                        keyboardType:
                                        TextInputType.emailAddress,
                                        validator: (v) =>
                                        v!.isEmpty ? "أدخل البريد الإلكتروني" : null,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildField(
                                        controller: passwordController,
                                        focusNode: _passwordFocus,
                                        label: "كلمة المرور",
                                        icon: Icons.lock_outline_rounded,
                                        obscureText: _obscurePassword,
                                        suffixIcon: GestureDetector(
                                          onTap: () => setState(() =>
                                          _obscurePassword =
                                          !_obscurePassword),
                                          child: Icon(
                                            _obscurePassword
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 19,
                                            color: Colors.white70,
                                          ),
                                        ),
                                        validator: (v) => v!.isEmpty
                                            ? "أدخل كلمة المرور"
                                            : null,
                                      ),
                                      const SizedBox(height: 14),

                                      // Remember me + forgot password
                                      Row(
                                        mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                        children: [
                                          GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => setState(() =>
                                            _rememberMe = !_rememberMe),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                AnimatedContainer(
                                                  duration: const Duration(
                                                      milliseconds: 150),
                                                  width: 18,
                                                  height: 18,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                    BorderRadius.circular(
                                                        5),
                                                    color: _rememberMe
                                                        ? _T.emeraldLight
                                                        : Colors.transparent,
                                                    border: Border.all(
                                                      color: _rememberMe
                                                          ? _T.emeraldLight
                                                          : Colors.white
                                                          .withOpacity(
                                                          0.55),
                                                      width: 1.4,
                                                    ),
                                                  ),
                                                  child: _rememberMe
                                                      ? const Icon(
                                                    Icons.check,
                                                    size: 13,
                                                    color: Color(
                                                        0xFF10241D),
                                                  )
                                                      : null,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  "تذكرني",
                                                  style: GoogleFonts.amiri(
                                                    fontSize: 14,
                                                    color: Colors.white,
                                                    fontWeight:
                                                    FontWeight.w700,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          GestureDetector(
                                            onTap: () async {
                                              if (emailController
                                                  .text.isNotEmpty) {
                                                await FirebaseAuth.instance
                                                    .sendPasswordResetEmail(
                                                  email: emailController.text
                                                      .trim(),
                                                );
                                                if (context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          "تم إرسال رابط إعادة ضبط كلمة المرور إلى بريدك الإلكتروني."),
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                            child: Text(
                                              "نسيت كلمة المرور؟",
                                              style: GoogleFonts.amiri(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 22),

                                      _GlassPrimaryButton(
                                        label: "تسجيل الدخول",
                                        isLoading: isLoading,
                                        onPressed: login,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 24),

                          GestureDetector(
                            onTap: () {
                              Navigator.pushReplacement(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => const RegisterScreen()),
                              );
                            },
                            child: RichText(
                              text: TextSpan(
                                text: "ليس لديك حساب؟ ",
                                style: GoogleFonts.amiri(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                                children: [
                                  TextSpan(
                                    text: "إنشاء حساب جديد",
                                    style: GoogleFonts.amiri(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required IconData icon,
    bool obscureText = false,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    final bool isFocused = focusNode.hasFocus;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: _T.curve,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFocused
              ? _T.emeraldLight
              : Colors.white.withOpacity(0.22),
          width: 1.4,
        ),
      ),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        obscureText: obscureText,
        keyboardType: keyboardType,
        validator: validator,
        cursorColor: _T.emeraldLight,
        style: const TextStyle(
          fontSize: 15,
          color: Colors.white,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            fontSize: 14,
            color: isFocused ? _T.emeraldLight : Colors.white70,
            fontWeight: FontWeight.w500,
          ),
          floatingLabelBehavior: FloatingLabelBehavior.auto,
          prefixIcon: Icon(
            icon,
            size: 19,
            color: isFocused ? _T.emeraldLight : Colors.white70,
          ),
          suffixIcon: suffixIcon,
          suffixIconConstraints:
          const BoxConstraints(minWidth: 32, minHeight: 32),
          isDense: true,
          contentPadding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          errorBorder: InputBorder.none,
          focusedErrorBorder: InputBorder.none,
          errorStyle: const TextStyle(
            fontSize: 11.5,
            color: _T.danger,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ── Shared scrim widgets, matching the onboarding screen exactly so
// the two flows feel like one continuous visual language.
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
              Colors.black.withOpacity(0.72),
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

// ── Primary CTA — solid emerald pill, tap-scale, crossfades to a
// spinner. Same interaction recipe as the onboarding CTA button.
class _GlassPrimaryButton extends StatefulWidget {
  final String label;
  final bool isLoading;
  final VoidCallback onPressed;

  const _GlassPrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  State<_GlassPrimaryButton> createState() => _GlassPrimaryButtonState();
}

class _GlassPrimaryButtonState extends State<_GlassPrimaryButton> {
  double _scale = 1;

  void _setScale(double value) {
    if (widget.isLoading) return;
    setState(() => _scale = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _setScale(0.97),
      onTapUp: (_) => _setScale(1),
      onTapCancel: () => _setScale(1),
      onTap: widget.isLoading ? null : widget.onPressed,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: Material(
            color: _T.emerald,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: widget.isLoading ? null : widget.onPressed,
              splashColor: Colors.white24,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: widget.isLoading
                      ? const SizedBox(
                    key: ValueKey("loading"),
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2.2,
                    ),
                  )
                      : Text(
                    widget.label,
                    key: const ValueKey("label"),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 0.1,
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