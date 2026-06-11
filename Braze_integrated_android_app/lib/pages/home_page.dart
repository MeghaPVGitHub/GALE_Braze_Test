import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import '../main.dart';

class HomePage extends StatefulWidget {
 const HomePage({super.key});

 @override
 State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
 @override
 void initState() {
 super.initState();
 braze.requestBannersRefresh(['homepage_top_banner']);
 }

 @override
 Widget build(BuildContext context) {
 return Padding(
 padding: const EdgeInsets.all(16),
 child: Column(
 children: [
 const SizedBox(height: 20),
 BrazeBannerView(placementId: 'homepage_top_banner'),
 ],
 ),
 );
 }
}