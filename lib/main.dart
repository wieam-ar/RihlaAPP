import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'data/servives/ads_service.dart';
import 'features/splash/splashScreen.dart';
import 'firebase_options.dart' hide Firebase;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await AdsService.init();
  InterstitialAdManager.instance.preload();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.white, // top bar
      statusBarIconBrightness: Brightness.dark, // icons black
      systemNavigationBarColor: Colors.white, // bottom bar
      systemNavigationBarIconBrightness: Brightness.dark, // icons black
    ),
  );

  runApp(const RihlaApp());
}

class RihlaApp extends StatelessWidget {
  const RihlaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Rihla',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color.fromARGB(255, 255, 255, 255),
      ),
      home: const SplashScreen(),
    );
  }
}