import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import 'screens/login_screen.dart';

// 1. Declare these globally so they are recognized by the whole app
final ValueNotifier<String?> brazeUserName = ValueNotifier<String?>(null);
final ValueNotifier<List<BrazeBanner>> globalBanners = ValueNotifier<List<BrazeBanner>>([]);

final BrazePlugin braze = BrazePlugin(
  customConfigs: {
    replayCallbacksConfigKey: true,
  },
);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  braze.initialize(
    "5d493ffc-d617-453d-816d-e40ccf2af227",
    "sdk.fra-02.braze.eu",
  );

  // Use the correct subscription method for v18.0.0
  braze.subscribeToBanners((List<BrazeBanner> banners) {
    debugPrint('🚩 Banners updated: ${banners.length}');
    globalBanners.value = banners; // Now recognized
  });

  runApp(const MyApp());
}
class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    // Subscribe to IAMs
    braze.subscribeToInAppMessages((BrazeInAppMessage message) {
      debugPrint('IAM received: ${message.message}');
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Flutter iOS Demo',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FC),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 16,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: Colors.grey.shade200),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Colors.indigo, width: 1.4),
          ),
        ),
      ),
      home: const LoginScreen(),
    );
  }
}