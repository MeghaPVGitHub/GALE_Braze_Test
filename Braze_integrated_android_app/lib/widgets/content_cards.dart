import 'package:flutter/material.dart';
import 'package:braze_plugin/braze_plugin.dart';

const _primary    = Color(0xFF3F3EFF);
const _softPurple = Color(0xFFEEEDFF);
const _textDark   = Color(0xFF0D0D1A);
const _textMid    = Color(0xFF6B7280);
const _border     = Color(0xFFEAECF0);

// ── SHARED SHELL ──────────────────────────
Widget _shell({required Widget child}) => Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );

// ── SHARED NETWORK IMAGE ──────────────────
Widget _networkImage(String url, {double? height, BorderRadius? radius}) =>
    ClipRRect(
      borderRadius: radius ?? BorderRadius.zero,
      child: Image.network(
        url,
        width: double.infinity,
        height: height,
        fit: BoxFit.cover,
        loadingBuilder: (_, child, prog) => prog == null
            ? child
            : Container(
                height: height ?? 160,
                color: _softPurple,
                child: const Center(
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _primary),
                ),
              ),
        errorBuilder: (_, __, ___) => Container(
          height: height ?? 160,
          color: _softPurple,
          child: const Center(
            child: Icon(Icons.broken_image_rounded,
                color: _primary, size: 36),
          ),
        ),
      ),
    );

// ─────────────────────────────────────────
// 1. IMAGE ONLY CARD
//    Full-width image, no text
// ─────────────────────────────────────────
class ImageOnlyCard extends StatelessWidget {
  final BrazeContentCard card;
  final VoidCallback onTap;

  const ImageOnlyCard({super.key, required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return _shell(
      child: GestureDetector(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: card.image.isNotEmpty
              ? _networkImage(
                  card.image,
                  height: 200,
                  radius: BorderRadius.circular(18),
                )
              : Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: _softPurple,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Center(
                    child: Icon(Icons.image_rounded,
                        color: _primary, size: 48),
                  ),
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// 2. CAPTIONED IMAGE CARD
//    Full-width image on top, text below
// ─────────────────────────────────────────
class CaptionedImageCard extends StatelessWidget {
  final BrazeContentCard card;
  final VoidCallback onTap;
  final VoidCallback onLinkTap;

  const CaptionedImageCard({
    super.key,
    required this.card,
    required this.onTap,
    required this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage    = card.image.isNotEmpty;
    final hasTitle    = card.title.isNotEmpty;
    final hasDesc     = card.description.isNotEmpty;
    final hasLinkText = card.url.isNotEmpty && card.linkText.isNotEmpty;

    return _shell(
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (hasImage)
              _networkImage(
                card.image,
                height: 180,
                radius: const BorderRadius.vertical(
                    top: Radius.circular(18)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasTitle)
                    Text(card.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textDark,
                          height: 1.3,
                        )),
                  if (hasTitle && hasDesc) const SizedBox(height: 6),
                  if (hasDesc)
                    Text(card.description,
                        style: const TextStyle(
                          fontSize: 14,
                          color: _textMid,
                          height: 1.5,
                        )),
                  if (hasLinkText) ...[
                    const SizedBox(height: 12),
                    GestureDetector(
                      onTap: onLinkTap,
                      child: Text(card.linkText,
                          style: const TextStyle(
                            color: _primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          )),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────
// 3. CLASSIC CARD
//    Row: thumbnail or icon left, text right
// ─────────────────────────────────────────
class ClassicCard extends StatelessWidget {
  final BrazeContentCard card;
  final VoidCallback onTap;
  final VoidCallback onLinkTap;

  const ClassicCard({
    super.key,
    required this.card,
    required this.onTap,
    required this.onLinkTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage    = card.image.trim().isNotEmpty;
    final hasTitle    = card.title.trim().isNotEmpty;
    final hasDesc     = card.description.trim().isNotEmpty;
    final hasLinkText = card.url.isNotEmpty && card.linkText.isNotEmpty;

    return _shell(
      child: GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // LEFT: thumbnail or icon
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: hasImage
                    ? Image.network(
                        card.image,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        loadingBuilder: (_, child, prog) =>
                            prog == null ? child : _iconBox(spinner: true),
                        errorBuilder: (_, __, ___) => _iconBox(),
                      )
                    : _iconBox(),
              ),

              const SizedBox(width: 12),

              // RIGHT: text
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (hasTitle)
                      Text(card.title,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _textDark,
                            height: 1.3,
                          )),
                    if (hasTitle && hasDesc) const SizedBox(height: 4),
                    if (hasDesc)
                      Text(card.description,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _textMid,
                            height: 1.45,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis),
                    if (hasLinkText) ...[
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: onLinkTap,
                        child: Text(card.linkText,
                            style: const TextStyle(
                              color: _primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            )),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _iconBox({bool spinner = false}) => Container(
        width: 60,
        height: 60,
        decoration: BoxDecoration(
          color: _softPurple,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: spinner
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: _primary),
                )
              : const Icon(Icons.notifications_rounded,
                  color: _primary, size: 26),
        ),
      );
}