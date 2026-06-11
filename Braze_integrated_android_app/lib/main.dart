import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import 'pages/auth_page.dart';

final BrazePlugin braze = BrazePlugin();

const String brazeApiKey = '52d68dcf-26ed-404c-8f0d-8408e7e222e1';
const String brazeRestEndpoint = 'https://rest.fra-02.braze.eu';
const String catalogName = 'products';

void main() {
 WidgetsFlutterBinding.ensureInitialized();

 braze.subscribeToInAppMessages((BrazeInAppMessage message) {});

 runApp(const MyApp()); // ✅ was missing
} // ✅ closing } for main() was missing

class MyApp extends StatelessWidget {
 const MyApp({super.key});

 @override
 Widget build(BuildContext context) {
 return const MaterialApp(
 debugShowCheckedModeBanner: false,
 home: AuthPage(),
 );
 }
}