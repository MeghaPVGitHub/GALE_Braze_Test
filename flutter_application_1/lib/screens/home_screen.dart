import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import 'package:flutter_application_1/main.dart';



class HomeScreen extends StatefulWidget {
  final String userEmail;
  const HomeScreen({super.key, required this.userEmail});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const String myPlacementId = "homepage_top_banner";
  static const String sideBarPlacementId = "side_content_bar";

  @override
  void initState() {
    super.initState();
    brazeUserName.value ??= widget.userEmail.split('@').first;
    braze.requestBannersRefresh([myPlacementId, sideBarPlacementId]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF7F8FC),
        elevation: 0,
        title: const Text(
          'Home',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            const SizedBox(height: 8),

            // ── FEATURED LABEL ─────────────────────────────────────────────
            const Text(
              'Featured',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),

            const SizedBox(height: 10),

            // ── TOP BANNER (full width) ────────────────────────────────────
            ValueListenableBuilder<List<BrazeBanner>>(
              valueListenable: globalBanners,
              builder: (context, banners, _) {
                final activeBanner = banners
                    .where((b) => b.placementId == myPlacementId)
                    .firstOrNull;

                if (activeBanner == null) return const SizedBox.shrink();

                return SizedBox(
                  width: double.infinity,
                  child: BrazeBannerView(placementId: myPlacementId),
                );
              },
            ),

            const SizedBox(height: 24),

            // ── SIDEBAR ────────────────────────────────────────────────────
            ValueListenableBuilder<List<BrazeBanner>>(
              valueListenable: globalBanners,
              builder: (context, banners, _) {
                final activeSideBanner = banners
                    .where((b) => b.placementId == sideBarPlacementId)
                    .firstOrNull;

                if (activeSideBanner == null) return const SizedBox.shrink();

                return Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: 160,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: BrazeBannerView(placementId: sideBarPlacementId),
                    ),
                  ),
                );
              },
            ),

          ],
        ),
      ),
    );
  }
}