import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:rihla/features/auth/login/loginScreen.dart';

// ─────────────────────────────────────────────
// Design tokens — mirrors loginScreen.dart / the onboarding flow:
// full-bleed photo, frosted glass card, emerald accent.
// ─────────────────────────────────────────────
abstract final class _T {
  static const emerald = Color(0xFF2E6F57);
  static const emeraldLight = Color(0xFF7FD4AE);
  static const ivory = Color(0xFFF6F5F1);
  static const danger = Color(0xFFE8998C);

  static const curve = Curves.easeOutCubic;
}

// Different onboarding frame than the login screen ("Make it yours"),
// so paging login → register feels like moving through the same set.
const _kAuthBackground = "assets/images/onb3.png";

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool isLoading = false;
  bool _obscurePassword = true;

  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _fadeAnim =
  CurvedAnimation(parent: _entrance, curve: _T.curve);
  late final Animation<Offset> _slideAnim = Tween<Offset>(
    begin: const Offset(0, 0.05),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _entrance, curve: _T.curve));

  @override
  void initState() {
    super.initState();
    for (final node in [_nameFocus, _emailFocus, _passwordFocus]) {
      node.addListener(() => setState(() {}));
    }
    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: emailController.text.trim(),
        password: passwordController.text.trim(),
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registration Successful")),
      );

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? "Error")),
      );
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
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

            const _BottomGradient(),
            const _TopScrim(),

            // ── Back to login — top left, glass pill (this screen has
            // no "skip", so the affordance sits where onboarding's did).
            SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: GestureDetector(
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
              ),
            ),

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
                            "إنشاء حساب جديد",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                              letterSpacing: -0.6,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            "سجّل للبدء في رحلتك الروحية واليومية",
                            textAlign: TextAlign.center,
                            style: GoogleFonts.amiri(
                              fontSize: 15,
                              color: Colors.white70,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 28),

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
                                        controller: nameController,
                                        focusNode: _nameFocus,
                                        label: "الاسم الكامل",
                                        icon: Icons.person_outline_rounded,
                                        validator: (v) => v!.isEmpty
                                            ? "أدخل الاسم الكامل"
                                            : null,
                                      ),
                                      const SizedBox(height: 16),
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
                                        validator: (v) => v!.length < 6
                                            ? "كلمة المرور يجب أن لا تقل عن 6 أحرف"
                                            : null,
                                      ),
                                      const SizedBox(height: 22),

                                      _GlassPrimaryButton(
                                        label: "إنشاء حساب جديد",
                                        isLoading: isLoading,
                                        onPressed: register,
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
                                    builder: (_) => const LoginScreen()),
                              );
                            },
                            child: RichText(
                              text: TextSpan(
                                text: "لديك حساب بالفعل؟ ",
                                style: GoogleFonts.amiri(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                                children: [
                                  TextSpan(
                                    text: "تسجيل الدخول",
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
          color:
          isFocused ? _T.emeraldLight : Colors.white.withOpacity(0.22),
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
            color: _T.danger,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

// ── Shared scrim widgets — identical to onboardingScreen.dart and
// loginScreen.dart, so all three screens read as one continuous flow.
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

// ── Primary CTA — same emerald pill + tap-scale + spinner-crossfade
// recipe used on login and onboarding.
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