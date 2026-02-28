import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:rihla_app/features/auth/login/loginScreen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int currentIndex = 0;

  final List<String> images = [
    "assets/images/onb1.png",
    "assets/images/onb2.png",
    "assets/images/onb3.png",
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
@override
void initState() {
  super.initState();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // top bar
      statusBarIconBrightness: Brightness.dark, // icons black
      
      systemNavigationBarColor: Colors.white, // bottom bar
      systemNavigationBarIconBrightness: Brightness.dark, // icons black
    ),
  );
}
  void nextPage() async {
    if (currentIndex < images.length - 1) {
      _controller.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      // ✅ LAST PAGE → SAVE & GO LOGIN
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('seenOnboarding', true);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
      );
    }
  }

  void previousPage() {
    if (currentIndex > 0) {
      _controller.previousPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView.builder(
        controller: _controller,
        itemCount: images.length,
        onPageChanged: (index) {
          setState(() {
            currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          return Stack(
            children: [
              /// Background Image
              SizedBox.expand(
                child: Image.asset(
                  images[index],
                  fit: BoxFit.cover,
                ),
              ),

              /// Dark Overlay
              Container(
                color: Colors.black.withOpacity(0.6),
              ),

              /// Content
              Positioned(
                left: 24,
                right: 24,
                bottom: 60,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Get Started",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      "Learn journey through beautifully designed lessons and build your knowledge step by step.",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 30),

                    /// Indicators
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        images.length,
                        (dotIndex) => AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin:
                              const EdgeInsets.symmetric(horizontal: 4),
                          width: currentIndex == dotIndex ? 20 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: currentIndex == dotIndex
                                ? const Color(0xFF2E6F57)
                                : Colors.white54,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 30),

                    /// Buttons
                    Row(
                      mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                      children: [
                        if (index != 0)
                          Expanded(
                            child: ElevatedButton(
                              onPressed: previousPage,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(30),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    vertical: 14),
                              ),
                              child: const Text("Back"),
                            ),
                          ),

                        if (index != 0)
                          const SizedBox(width: 16),

                        Expanded(
                          child: ElevatedButton(
                            onPressed: nextPage,
                            style: ElevatedButton.styleFrom(
                              backgroundColor:
                                  const Color(0xFF2E6F57),
                              shape: RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius.circular(30),
                              ),
                              padding: const EdgeInsets.symmetric(
                                  vertical: 14),
                            ),
                            child: Text(
                              index == images.length - 1
                                  ? "Finish"
                                  : "Next",
                              style: const TextStyle(
                                  color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}