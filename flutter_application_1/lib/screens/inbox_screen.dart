import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';
import 'package:flutter_application_1/main.dart';
import 'package:url_launcher/url_launcher.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// InboxScreen — Braze Content Cards Feed
//
// Integrations included:
//  ✅ Content Cards (subscribe, refresh, impression, click, dismiss)
//  ✅ All 4 card types: image (banner), captioned_image, classic, text announcement
//  ✅ Pinned cards always first
//  ✅ Expiry filtering (expiresAt unix timestamp)
//  ✅ brazeactions:// deep link handler (logCustomEvent, setUserAttribute,
//     setEmailNotificationSubscriptionType, setPushNotificationSubscriptionType,
//     addToCustomAttributeArray, removeFromCustomAttributeArray,
//     incrementCustomUserAttribute, uri)
//  ✅ User attribute setters (all standard + custom types)
//  ✅ Pull-to-refresh + auto-refresh on app foreground
//  ✅ Swipe-to-dismiss (only if card.dismissable)
//  ✅ Unread / read badge indicator (dot + count in AppBar)
//  ✅ Impression deduplication (logs once per card per session)
//  ✅ In-app message listener wired
//  ✅ SDK flush helper
//  ✅ Debug menu (long-press AppBar ⋮)
// ═══════════════════════════════════════════════════════════════════════════════

class InboxScreen extends StatefulWidget {
  /// Optional callback fired whenever the unread card count changes.
  /// Wire this to your bottom-nav badge.
  final ValueChanged<int>? onUnreadCountChanged;

  const InboxScreen({super.key, this.onUnreadCountChanged});

  @override
  State<InboxScreen> createState() => _InboxScreenState();
}

class _InboxScreenState extends State<InboxScreen> with WidgetsBindingObserver {
  // ─── State ────────────────────────────────────────────────────────────────
  List<BrazeContentCard> _cards = [];
  bool _loading = true;
  bool _hasError = false;

  // Tracks cards already logged as impressions this session
  final Set<String> _loggedImpressions = {};

  // Tracks which card IDs the user has tapped (read)
  final Set<String> _readCardIds = {};

  // ─── Lifecycle ────────────────────────────────────────────────────────────
  // @override
  // void initState() {
  //   super.initState();
  //   WidgetsBinding.instance.addObserver(this);
  //   _subscribeToContentCards();
  //   _subscribeToInAppMessages();
  //   braze.requestContentCardsRefresh();
  // }

  @override
void initState() {
  super.initState();
  WidgetsBinding.instance.addObserver(this);
  _subscribeToContentCards();
  _subscribeToInAppMessages();
  braze.requestContentCardsRefresh();

  // Second refresh after delay — catches test sends that arrive slightly late
  Future.delayed(const Duration(seconds: 2), () {
    if (mounted) braze.requestContentCardsRefresh();
  });

  // Third refresh — ensures test sends from Braze dashboard are caught
  Future.delayed(const Duration(seconds: 5), () {
    if (mounted) braze.requestContentCardsRefresh();
  });
}

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Re-request cards when app returns to foreground
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      braze.requestContentCardsRefresh();
    }
  }

  // ─── Content Card Subscription ────────────────────────────────────────────
  void _subscribeToContentCards() {
    braze.subscribeToContentCards((List<BrazeContentCard> cards) {
      debugPrint('🃏 Content cards received: ${cards.length}');
      _debugPrintCards(cards);

      if (!mounted) return;

      final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;

      final valid = cards.where((c) {
        if (c.isControl) return false;                                 // A/B control — never render
        if (c.expiresAt != -1 && c.expiresAt <= nowSec) return false; // expired
        return true;
      }).toList();

      // Pinned cards always appear first — driven by card.pinned from Braze
      final pinned = valid.where((c) => c.pinned).toList()
        ..sort((a, b) => b.created.compareTo(a.created));
      final rest = valid.where((c) => !c.pinned).toList()
        ..sort((a, b) => b.created.compareTo(a.created));
      final sorted = [...pinned, ...rest];

      // Notify parent of unread count (for bottom-nav badge)
      final unreadCount = sorted.where((c) => !_readCardIds.contains(c.id)).length;
      widget.onUnreadCountChanged?.call(unreadCount);

      setState(() {
        _cards    = sorted;
        _loading  = false;
        _hasError = false;
      });
    });
  }

  // ─── In-App Message Subscription ─────────────────────────────────────────
  // Braze auto-displays IAMs by default.
  // Subscribe here only if you need to intercept for custom rendering.
  void _subscribeToInAppMessages() {
    braze.subscribeToInAppMessages((BrazeInAppMessage message) {
      debugPrint('📨 IAM received: ${message.message}');
      debugPrint('   type: ${message.messageType}');
      debugPrint('   extras: ${message.extras}');
    });
  }

  // ─── brazeactions:// Handler ──────────────────────────────────────────────
  // Decodes brazeactions://v1/<base64-utf16le> URLs set in the Braze dashboard.
  // All action types come from Braze — nothing hardcoded.
  Future<void> _handleBrazeActionUrl(Uri uri) async {
    try {
      final encoded    = uri.pathSegments.last;
      final normalized = base64Url.normalize(encoded);
      final bytes      = base64Url.decode(normalized);

      // UTF-16 LE decode (Braze encoding format)
      final codeUnits = <int>[];
      for (int i = 0; i + 1 < bytes.length; i += 2) {
        final unit = bytes[i] | (bytes[i + 1] << 8);
        if (unit != 0) codeUnits.add(unit);
      }

      final jsonStr = String.fromCharCodes(codeUnits);
      debugPrint('🔓 Braze action decoded: $jsonStr');

      final action = jsonDecode(jsonStr) as Map<String, dynamic>;
      final type   = action['type'] as String?;
      final args   = action['args'] as List<dynamic>? ?? [];

      switch (type) {

        // ── Log a custom event ─────────────────────────────────────────────
        // Braze dashboard: On Click Behavior → "Log Custom Event"
        case 'logCustomEvent':
          if (args.isNotEmpty) {
            final eventName = args[0] as String;
            final props = args.length > 1
                ? Map<String, dynamic>.from(args[1] as Map)
                : <String, dynamic>{};
            braze.logCustomEvent(eventName, properties: props);
            debugPrint('🔥 Custom event: $eventName  props: $props');
          }
          break;

        // ── Set a user attribute ───────────────────────────────────────────
        // Braze dashboard: On Click Behavior → "Set User Attribute"
        case 'setUserAttribute':
          if (args.length >= 2) _setUserAttribute(args[0] as String, args[1]);
          break;

        // ── Add to custom attribute array ──────────────────────────────────
        case 'addToCustomAttributeArray':
          if (args.length >= 2) {
            braze.addToCustomAttributeArray(args[0] as String, args[1] as String);
          }
          break;

        // ── Remove from custom attribute array ────────────────────────────
        case 'removeFromCustomAttributeArray':
          if (args.length >= 2) {
            braze.removeFromCustomAttributeArray(args[0] as String, args[1] as String);
          }
          break;

        // ── Increment a numeric attribute ──────────────────────────────────
        case 'incrementCustomUserAttribute':
          if (args.length >= 2) {
            braze.incrementCustomUserAttribute(args[0] as String, args[1] as int);
          }
          break;

        // ── Email subscription ─────────────────────────────────────────────
        // Braze dashboard: On Click Behavior → "Set Email Subscription"
        case 'setEmailNotificationSubscriptionType':
          if (args.isNotEmpty) {
            braze.setEmailNotificationSubscriptionType(
              _parseSubscriptionType(args[0] as String),
            );
          }
          break;

        // ── Push subscription ──────────────────────────────────────────────
        // Braze dashboard: On Click Behavior → "Set Push Subscription"
        case 'setPushNotificationSubscriptionType':
          if (args.isNotEmpty) {
            braze.setPushNotificationSubscriptionType(
              _parseSubscriptionType(args[0] as String),
            );
          }
          break;

        // ── Open a URL ────────────────────────────────────────────────────
        // Braze dashboard: On Click Behavior → "Open Web URL"
        case 'uri':
          if (args.isNotEmpty) {
            final targetUri  = Uri.tryParse(args[0] as String);
            final useWebView = args.length > 1 ? args[1] as bool : false;
            if (targetUri != null) {
              await launchUrl(
                targetUri,
                mode: useWebView
                    ? LaunchMode.inAppWebView
                    : LaunchMode.externalApplication,
              );
            }
          }
          break;

        default:
          debugPrint('⚠️ Unknown brazeaction type: $type');
      }
    } catch (e) {
      debugPrint('❌ brazeactions error: $e');
    }
  }

  // ─── User Attribute Setter ────────────────────────────────────────────────
  // Routes to correct Braze setter based on key and value type.
  // Nothing hardcoded — key and value come from Braze dashboard action.
  void _setUserAttribute(String key, dynamic value) {
    debugPrint('👤 Setting user attribute: $key = $value');
    if (value is String) {
      switch (key) {
        case 'email':      braze.setEmail(value);       break;
        case 'first_name': braze.setFirstName(value);   break;
        case 'last_name':  braze.setLastName(value);    break;
        case 'phone':      braze.setPhoneNumber(value); break;
        case 'language':   braze.setLanguage(value);    break;
        case 'country':    braze.setCountry(value);     break;
        case 'home_city':  braze.setHomeCity(value);    break;
        default:           braze.setStringCustomUserAttribute(key, value);
      }
    } else if (value is int) {
      braze.setIntCustomUserAttribute(key, value);
    } else if (value is double) {
      braze.setDoubleCustomUserAttribute(key, value);
    } else if (value is bool) {
      braze.setBoolCustomUserAttribute(key, value);
    } else if (value is List) {
      for (final item in value) {
        if (item is String) braze.addToCustomAttributeArray(key, item);
      }
    }
  }

  // SubscriptionType enum — correct values for braze_plugin v18
  SubscriptionType _parseSubscriptionType(String sub) {
    switch (sub) {
      case 'opted_in':   return SubscriptionType.opted_in;
      case 'subscribed': return SubscriptionType.subscribed;
      default:           return SubscriptionType.unsubscribed;
    }
  }

  // ─── Card Tap ─────────────────────────────────────────────────────────────
  // Handles all Braze click behaviors — driven entirely by dashboard config.
  Future<void> _handleCardTap(BrazeContentCard card) async {
    // Always log click for Braze analytics
    braze.logContentCardClicked(card);

    // Mark as read locally — removes unread dot
    setState(() => _readCardIds.add(card.id));

    if (card.url.isEmpty) return;

    final uri = Uri.tryParse(card.url);
    if (uri == null) return;

    if (uri.scheme == 'brazeactions') {
      // Native Braze action — decode and execute
      await _handleBrazeActionUrl(uri);
    } else if (uri.scheme == 'http' || uri.scheme == 'https') {
      // Web URL — respect useWebView flag from Braze dashboard
      await launchUrl(
        uri,
        mode: card.useWebView
            ? LaunchMode.inAppWebView
            : LaunchMode.externalApplication,
      );
    } else {
      // Deep link / custom scheme — let OS handle it
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  // ─── Card Dismiss ─────────────────────────────────────────────────────────
  // Only reachable if card.dismissable = true in Braze dashboard
  void _dismissCard(BrazeContentCard card) {
    braze.logContentCardDismissed(card);
    setState(() {
      _cards.removeWhere((c) => c.id == card.id);
      _loggedImpressions.remove(card.id);
    });
  }

  // ─── Pull-to-Refresh ──────────────────────────────────────────────────────
  Future<void> _onRefresh() async {
    setState(() => _loading = true);
    braze.requestContentCardsRefresh();
    // Wait up to 3s for SDK to deliver update via subscription callback
    await Future.delayed(const Duration(seconds: 3));
    if (mounted && _loading) setState(() => _loading = false);
  }

  // ─── Debug Menu ───────────────────────────────────────────────────────────
  void _showDebugMenu() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _DebugMenu(
        onTestEvent: () {
          Navigator.pop(context);
          braze.logCustomEvent('inbox_test_trigger', properties: {
            'source': 'debug_menu',
            'timestamp': DateTime.now().toIso8601String(),
          });
          braze.requestImmediateDataFlush();
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted) _onRefresh();
          });
          _showSnack('Test event fired — refreshing in 2s');
        },
        onWipeData: () {
          Navigator.pop(context);
          braze.wipeData();
          setState(() {
            _cards = [];
            _loggedImpressions.clear();
            _readCardIds.clear();
          });
          _showSnack('Braze data wiped');
        },
        onFlushEvents: () {
          Navigator.pop(context);
          braze.requestImmediateDataFlush();
          _showSnack('Events flushed to Braze');
        },
        onRefresh: () {
          Navigator.pop(context);
          _onRefresh();
        },
        onLogLocation: () {
          Navigator.pop(context);
          // FIX: correct param is 'accuracy' not 'horizontalAccuracy'
          braze.setLastKnownLocation(
            latitude: 37.7749,
            longitude: -122.4194,
            altitude: 10.0,
            accuracy: 5.0,         // ✅ correct — not horizontalAccuracy
            verticalAccuracy: 5.0,
          );
          _showSnack('Location logged (SF example)');
        },
      ),
    );
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  // ─── Debug Print ──────────────────────────────────────────────────────────
  void _debugPrintCards(List<BrazeContentCard> cards) {
    for (var card in cards) {
      debugPrint('--- Card ---');
      debugPrint('id:          ${card.id}');
      debugPrint('type:        ${card.type}');
      debugPrint('title:       ${card.title}');
      debugPrint('description: ${card.description}');
      debugPrint('image:       ${card.image}');
      debugPrint('url:         ${card.url}');
      debugPrint('linkText:    ${card.linkText}');
      debugPrint('pinned:      ${card.pinned}');
      debugPrint('dismissable: ${card.dismissable}');
      debugPrint('useWebView:  ${card.useWebView}');
      debugPrint('isControl:   ${card.isControl}');
      debugPrint('expiresAt:   ${card.expiresAt}');
      debugPrint('extras:      ${card.extras}');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // CARD BUILDER
  // card.type is a String in braze_plugin v18 — NOT a BrazeCardType enum
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildCard(BrazeContentCard card) {
    if (card.isControl) return const SizedBox.shrink();

    // Impression — deduplicated per session
    if (!_loggedImpressions.contains(card.id)) {
      _loggedImpressions.add(card.id);
      braze.logContentCardImpression(card);
    }

    // Route by card.type string — type drives layout, not content sniffing
    // card.type values from Braze Flutter plugin:
    //   'image'           → Banner image only
    //   'captioned_image' → Hero image + text
    //   'classic'         → Thumbnail + text OR text only (when no image)
    Widget cardContent;
    switch (card.type.toLowerCase()) {
      case 'image':
        cardContent = _buildImageOnlyCard(card);
        break;
      case 'captioned_image':
        cardContent = _buildCaptionedImageCard(card);
        break;
      case 'classic':
        default:
          // ✅ Image-only banner: classic card with image but NO title, description, or linkText
          if (card.image.isNotEmpty && card.title.isEmpty && card.description.isEmpty && card.linkText.isEmpty) {
            cardContent = _buildImageOnlyCard(card);
          } else if (card.image.isNotEmpty) {
            cardContent = _buildClassicCard(card);
          } else {
            cardContent = _buildTextAnnouncementCard(card);
          }
        break;
    }

    final isUnread = !_readCardIds.contains(card.id);

    return Dismissible(
      key: Key(card.id),
      // Swipe-to-dismiss only if Braze dashboard marks card as dismissable
      direction: card.dismissable
          ? DismissDirection.endToStart
          : DismissDirection.none,
      onDismissed: (_) => _dismissCard(card),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white, size: 26),
      ),
      child: GestureDetector(
        onTap: () => _handleCardTap(card),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: cardContent,
              ),
              // Unread blue dot — shown until user taps the card
              if (isUnread)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: Color(0xFF0088CC),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ── 1. IMAGE ONLY — card.type = 'image' ───────────────────────────────────
  // Full-width image only, no text ever.
  // FIX: imageAspectRatio not exposed in Flutter plugin v18 — use fixed 16:9
  Widget _buildImageOnlyCard(BrazeContentCard card) {
  return AspectRatio(
    aspectRatio: 16 / 9,
    child: Image.network(
      card.image,
      fit: BoxFit.cover,
      width: double.infinity,
      height: 200,
      
      errorBuilder: (_, __, ___) => _imagePlaceholder(height: null),
    ),
  );
}

  // ── 2. CAPTIONED IMAGE — card.type = 'captioned_image' ────────────────────
  // Full-width hero image + title (required) + description (optional)
  // + linkText (optional) + pinned indicator
  Widget _buildCaptionedImageCard(BrazeContentCard card) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Image.network(
          card.image,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _imagePlaceholder(height: 200),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _titleRow(card),
              if (card.description.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  card.description,
                  style: TextStyle(
                      color: Colors.grey.shade700, fontSize: 14, height: 1.5),
                ),
              ],
              if (card.linkText.isNotEmpty) ...[
                const SizedBox(height: 8),
                _linkText(card.linkText, fontSize: 14),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ── 3. CLASSIC with image — card.type = 'classic', image present ───────────
  // Small square thumbnail left + title + description + linkText right
  Widget _buildClassicCard(BrazeContentCard card) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              card.image,
              width: 60,
              height: 60,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.image_outlined,
                    color: Colors.grey.shade300, size: 28),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(child: _textBlock(card, titleFontSize: 15, bodyFontSize: 13)),
        ],
      ),
    );
  }

  // ── 4. TEXT ANNOUNCEMENT — card.type = 'classic', no image ────────────────
  // Title + optional description + optional linkText — image never rendered
  Widget _buildTextAnnouncementCard(BrazeContentCard card) {
    return Padding(
      padding: const EdgeInsets.all(14),
      child: _textBlock(card, titleFontSize: 16, bodyFontSize: 14),
    );
  }

  // ─── Shared Sub-Widgets ───────────────────────────────────────────────────
  Widget _titleRow(BrazeContentCard card, {double fontSize = 16}) {
    if (card.title.isEmpty) return const SizedBox.shrink();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            card.title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              color: Colors.black,
            ),
          ),
        ),
        // Pin icon — driven by card.pinned from Braze dashboard
        if (card.pinned)
          const Padding(
            padding: EdgeInsets.only(left: 6),
            child: Icon(Icons.push_pin, size: 14, color: Colors.grey),
          ),
      ],
    );
  }

  Widget _textBlock(
    BrazeContentCard card, {
    required double titleFontSize,
    required double bodyFontSize,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _titleRow(card, fontSize: titleFontSize),
        if (card.description.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            card.description,
            style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: bodyFontSize,
                height: 1.5),
          ),
        ],
        // linkText = "Call to Action Text" from Braze dashboard — never hardcoded
        if (card.linkText.isNotEmpty) ...[
          const SizedBox(height: 6),
          _linkText(card.linkText, fontSize: bodyFontSize),
        ],
      ],
    );
  }

  Widget _linkText(String text, {required double fontSize}) {
    return Text(
      text,
      style: TextStyle(
        color: const Color(0xFF0088CC),
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _imagePlaceholder({required double? height}) {
    return Container(
      width: double.infinity,
      height: height,
      color: Colors.grey.shade100,
      child: Center(
        child: Icon(Icons.image_outlined,
            color: Colors.grey.shade300, size: 48),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final unreadCount =
        _cards.where((c) => !_readCardIds.contains(c.id)).length;

    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        title: const Text('Inbox'),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          // Unread count badge in AppBar
          if (unreadCount > 0)
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0088CC),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          // Debug menu — long-press to open
          GestureDetector(
            onLongPress: _showDebugMenu,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Icon(Icons.more_vert),
            ),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _hasError
              ? _buildErrorState()
              : _cards.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: _onRefresh,
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        itemCount: _cards.length,
                        itemBuilder: (context, index) =>
                            _buildCard(_cards[index]),
                      ),
                    ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.inbox_outlined, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('No messages yet',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          const SizedBox(height: 8),
          TextButton(onPressed: _onRefresh, child: const Text('Refresh')),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.wifi_off_outlined, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text('Could not load messages',
              style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
          const SizedBox(height: 8),
          TextButton(onPressed: _onRefresh, child: const Text('Try again')),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DEBUG MENU — long-press the ⋮ AppBar icon to open
// FIX: removed requestPushPermission — not available in braze_plugin v18
//      Push permission must be requested natively in AppDelegate.swift (iOS)
// ═══════════════════════════════════════════════════════════════════════════════
class _DebugMenu extends StatelessWidget {
  final VoidCallback onTestEvent;
  final VoidCallback onWipeData;
  final VoidCallback onFlushEvents;
  final VoidCallback onRefresh;
  final VoidCallback onLogLocation;

  const _DebugMenu({
    required this.onTestEvent,
    required this.onWipeData,
    required this.onFlushEvents,
    required this.onRefresh,
    required this.onLogLocation,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.bug_report_outlined, size: 18),
                  SizedBox(width: 8),
                  Text('Braze Debug',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, fontSize: 15)),
                ],
              ),
            ),
            const Divider(height: 1),
            _DebugTile(
              icon: Icons.send_outlined,
              label: 'Fire test event + refresh',
              subtitle: 'Logs inbox_test_trigger custom event',
              onTap: onTestEvent,
            ),
            _DebugTile(
              icon: Icons.refresh,
              label: 'Force refresh cards',
              subtitle: 'Calls requestContentCardsRefresh()',
              onTap: onRefresh,
            ),
            _DebugTile(
              icon: Icons.upload_outlined,
              label: 'Flush events now',
              subtitle: 'Calls requestImmediateDataFlush()',
              onTap: onFlushEvents,
            ),
            _DebugTile(
              icon: Icons.location_on_outlined,
              label: 'Log example location',
              subtitle: 'Logs SF coordinates via setLastKnownLocation()',
              onTap: onLogLocation,
            ),
            _DebugTile(
              icon: Icons.delete_forever_outlined,
              label: 'Wipe Braze data',
              subtitle: '⚠️ Irreversible — clears all local SDK data',
              onTap: onWipeData,
              destructive: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _DebugTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;
  final bool destructive;

  const _DebugTile({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
    this.destructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = destructive ? Colors.red.shade600 : null;
    return ListTile(
      leading: Icon(icon, size: 20, color: color),
      title: Text(label, style: TextStyle(fontSize: 14, color: color)),
      subtitle: Text(subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
      onTap: onTap,
      dense: true,
    );
  }
}