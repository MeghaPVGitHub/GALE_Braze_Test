import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import 'package:url_launcher/url_launcher.dart';
import '../main.dart';
import '../widgets/content_cards.dart';

class InboxPage extends StatefulWidget {
  const InboxPage({super.key});

  @override
  State<InboxPage> createState() => _InboxPageState();
}

class _InboxPageState extends State<InboxPage> with WidgetsBindingObserver {
  List<BrazeContentCard> _cards = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    braze.subscribeToContentCards((List<BrazeContentCard> cards) {
      if (!mounted) return;

      debugPrint('🔥 TOTAL CARDS RECEIVED: ${cards.length}');

      for (final c in cards) {
        try {
          final json = jsonDecode(c.contentCardJsonString) as Map<String, dynamic>;
          debugPrint('🃏 id="${c.id}" tp="${json['tp']}" type="${json['type']}" title="${c.title}"');
          debugPrint('🔍 ALL KEYS: ${json.keys.toList()}');
          debugPrint('🔍 card.type.toString()="${c.type}"');
          debugPrint('📅 created=${_getCreatedTime(c)} title="${c.title}"');
        } catch (_) {
          debugPrint('🃏 id="${c.id}" (json parse failed)');
        }
      }

      // Sort: newest first
      cards.sort((a, b) => _getCreatedTime(b).compareTo(_getCreatedTime(a)));

      // Log impressions
      for (final card in cards) {
        braze.logContentCardImpression(card);
      }

      setState(() {
        _cards = cards;
        _loading = false;
      });
    });

    _requestCards();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _requestCards();
    }
  }

  void _requestCards() {
    setState(() => _loading = true);
    braze.requestContentCardsRefresh();
    Future.delayed(const Duration(seconds: 5), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  // ─────────────────────────────────────────
  // CREATED TIME — for sorting newest first
  // ─────────────────────────────────────────
  int _getCreatedTime(BrazeContentCard card) {
    try {
      final json = jsonDecode(card.contentCardJsonString) as Map<String, dynamic>;
      final created = json['created'];
      if (created is int)    return created;
      if (created is double) return created.toInt();
      if (created is String) return int.tryParse(created) ?? 0;
    } catch (e) {
      debugPrint('❌ getCreatedTime error: $e');
    }
    // Fallback to card.created property
    return card.created.toInt();
  }

  // ─────────────────────────────────────────
  // TYPE DETECTION
  // ─────────────────────────────────────────
  String _getCardType(BrazeContentCard card) {
    try {
      final json = jsonDecode(card.contentCardJsonString) as Map<String, dynamic>;

      // Try 'tp' field first
      final tp = (json['tp'] as String? ?? '').toLowerCase().trim();
      debugPrint('🧠 tp="$tp"');
      if (tp == 'ab-image-only')                 return 'image';
      if (tp == 'ab-captioned-image')            return 'captioned';
      if (tp == 'ab-classic' || tp == 'ab-news') return 'classic';

      // Try 'type' field
      final type = (json['type'] as String? ?? '').toLowerCase().trim();
      debugPrint('🧠 type="$type"');
      if (type == 'ab-image-only')                   return 'image';
      if (type == 'ab-captioned-image')              return 'captioned';
      if (type == 'ab-classic' || type == 'ab-news') return 'classic';

      // Try card.type enum toString
      final enumStr = card.type.toString().toLowerCase();
      debugPrint('🧠 card.type.toString()="$enumStr"');
      if (enumStr.contains('imageonly') || enumStr.contains('image_only')) return 'image';
      if (enumStr.contains('captioned'))                                    return 'captioned';
      if (enumStr.contains('classic') || enumStr.contains('news'))          return 'classic';

    }  catch (e) {
      debugPrint('❌ Type detection error: $e');
    }

    // Shape-based fallback
    final hasImage = card.image.trim().isNotEmpty;
    final hasTitle = card.title.trim().isNotEmpty;
    final hasDesc  = card.description.trim().isNotEmpty;

    debugPrint('⚠️ Shape fallback — image=$hasImage title=$hasTitle desc=$hasDesc');

    // Image-only: has image, no title, no description
    if (hasImage && !hasTitle && !hasDesc) return 'image';

    debugPrint('⚠️ Defaulting to classic');
    return 'classic';
  }

  // ─────────────────────────────────────────
  // TAP HANDLER — whole card
  // fires logContentCardClicked + custom event
  // ─────────────────────────────────────────
  Future<void> _handleTap(BrazeContentCard card) async {
    braze.logContentCardClicked(card);
    braze.logCustomEvent('content_card_clicked', properties: {
      'card_id': card.id,
      'card_title': card.title,
    });

    if (card.url.isEmpty) return;
    final uri = Uri.tryParse(card.url);
    if (uri == null) return;

    if (uri.scheme == 'brazeactions') {
      await _handleBrazeAction(uri);
      return;
    }

    await launchUrl(
      uri,
      mode: card.useWebView
          ? LaunchMode.inAppWebView
          : LaunchMode.externalApplication,
    );
  }

  // ─────────────────────────────────────────
  // LINK TAP HANDLER — link text only
  // fires logContentCardClicked only
  // ─────────────────────────────────────────
  Future<void> _handleLinkTap(BrazeContentCard card) async {
    braze.logContentCardClicked(card);

    if (card.url.isEmpty) return;
    final uri = Uri.tryParse(card.url);
    if (uri == null) return;

    if (uri.scheme == 'brazeactions') {
      await _handleBrazeAction(uri);
      return;
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(
        uri,
        mode: card.useWebView
            ? LaunchMode.inAppWebView
            : LaunchMode.externalApplication,
      );
    }
  }

  // ─────────────────────────────────────────
  // BRAZE ACTION HANDLER
  // ─────────────────────────────────────────
  Future<void> _handleBrazeAction(Uri uri) async {
    try {
      final encoded = uri.pathSegments.last;
      final bytes = base64Url.decode(base64Url.normalize(encoded));
      final codeUnits = <int>[];
      for (int i = 0; i + 1 < bytes.length; i += 2) {
        final unit = bytes[i] | (bytes[i + 1] << 8);
        if (unit != 0) codeUnits.add(unit);
      }
      final jsonStr = String.fromCharCodes(codeUnits);
      final action = jsonDecode(jsonStr);
      debugPrint('🎯 Braze action: $action');
      if (action['type'] == 'logCustomEvent') {
        braze.logCustomEvent(action['args'][0]);
      }
    } catch (e) {
      debugPrint('❌ Braze action parse error: $e');
    }
  }

  // ─────────────────────────────────────────
  // UI
  // ─────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF3F3EFF)),
      );
    }

    if (_cards.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.inbox_rounded, size: 56,
                color: Color(0xFFEAECF0)),
            const SizedBox(height: 12),
            const Text('No messages yet',
                style: TextStyle(color: Color(0xFF6B7280))),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _requestCards,
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _requestCards(),
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _cards.length,
        itemBuilder: (_, i) {
          final card = _cards[i];
          final type = _getCardType(card);
          debugPrint('📦 card[$i] type="$type" title="${card.title}"');

          switch (type) {
            case 'image':
              return ImageOnlyCard(
                card: card,
                onTap: () => _handleTap(card),
              );
            case 'captioned':
              return CaptionedImageCard(
                card: card,
                onTap: () => _handleTap(card),
                onLinkTap: () => _handleLinkTap(card),
              );
            default:
              return ClassicCard(
                card: card,
                onTap: () => _handleTap(card),
                onLinkTap: () => _handleLinkTap(card),
              );
          }
        },
      ),
    );
  }
}