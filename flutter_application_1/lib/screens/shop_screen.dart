import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_application_1/main.dart';
import '../models/product.dart';


class CartItem {
  final Product product;
  int qty;
  CartItem({required this.product, this.qty = 1});
  double get subtotal => product.price * qty;
}

class _BrazeCatalogService {
  static const String _endpoint = 'https://rest.fra-02.braze.eu';
  static const String _apiKey   = '972a9952-8504-4987-8ce3-aa68665a608c';
  static const String _catalog  = 'products';

  static Future<List<Product>> fetchProducts() async {
    final uri = Uri.parse('$_endpoint/catalogs/$_catalog/items');
    final response = await http.get(uri, headers: {
      'Authorization': 'Bearer $_apiKey',
      'Content-Type': 'application/json',
    });
    if (response.statusCode == 200) {
      final body  = jsonDecode(response.body) as Map<String, dynamic>;
      final items = (body['items'] as List<dynamic>? ?? []);
      return items.map((e) => Product.fromBrazeJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Catalog fetch failed: ${response.statusCode}');
  }

  static Future<void> decrementQuantity({
    required String itemId,
    required int currentQuantity,
    required int soldQty,
  }) async {
    final newQty = (currentQuantity - soldQty).clamp(0, 999999);
    final uri = Uri.parse('$_endpoint/catalogs/$_catalog/items/$itemId');
    final response = await http.patch(
      uri,
      headers: {
        'Authorization': 'Bearer $_apiKey',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'items': [{'quantity': newQty}]
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 202) {
      debugPrint('❌ Catalog PATCH failed for $itemId: ${response.statusCode} ${response.body}');
    } else {
      debugPrint('✅ Catalog updated: $itemId quantity → $newQty');
    }
  }
}

class _Ev {
  static void addToCart(Product p) => braze.logCustomEvent('add_to_cart', properties: {
    'product_id': p.id, 'product_name': p.name, 'price': p.price, 'category': p.category,
  });

  static void removeFromCart(Product p) => braze.logCustomEvent('remove_from_cart', properties: {
    'product_id': p.id, 'product_name': p.name, 'price': p.price,
  });

  static void checkoutStarted(int n, double t) => braze.logCustomEvent('checkout_started', properties: {
    'item_count': n, 'total_amount': t,
  });

  static void orderCompleted(String id, int n, double t) => braze.logCustomEvent('order_completed', properties: {
    'order_id': id, 'item_count': n, 'total_amount': t,
  });

  /// Fired once per line item so Braze Canvas / webhook can target the
  /// exact catalog item and decrement its quantity via the Catalog API.
  static void itemPurchased({
    required String orderId,
    required String itemId,
    required String itemName,
    required String category,
    required double price,
    required int qty,
  }) => braze.logCustomEvent('item_purchased', properties: {
    'order_id':   orderId,
    'item_id':    itemId,
    'item_name':  itemName,
    'category':   category,
    'price':      price,
    'quantity':   qty,
    'catalog':    'products',   // tells the webhook which catalog to PATCH
  });

  /// Fired when a user taps "Notify me" on an out-of-stock product.
  /// Braze can use this to trigger a back-in-stock Canvas when qty > 0.
  static void backInStockRequested(Product p) => braze.logCustomEvent('back_in_stock_requested', properties: {
    'item_id':   p.id,
    'item_name': p.name,
    'category':  p.category,
    'catalog':   'products',
  });

  static void productViewed(Product p) => braze.logCustomEvent('product_viewed', properties: {
    'product_id': p.id, 'product_name': p.name, 'category': p.category,
  });
}

class ShopScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cart;
  final Function(Map<String, dynamic>) onAddToCart;
  final VoidCallback onCheckout;

  const ShopScreen({
    super.key,
    required this.cart,
    required this.onAddToCart,
    required this.onCheckout,
  });

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> with SingleTickerProviderStateMixin {
  List<Product>               _products = [];
  final Map<String, CartItem> _cart     = {};
  bool    _loading  = true;
  String? _error;
  bool    _cartOpen = false;

  late AnimationController _cartAnim;
  late Animation<Offset>   _cartSlide;

  static const _bg         = Color(0xFFF7F8FC);
  static const _surface    = Colors.white;
  static const _primary    = Color(0xFF3F3EFF);
  static const _softPurple = Color(0xFFEEEDFF);
  static const _textDark   = Color(0xFF0D0D1A);
  static const _textMid    = Color(0xFF6B7280);
  static const _border     = Color(0xFFEAECF0);

  @override
  void initState() {
    super.initState();
    _cartAnim  = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
    _cartSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
        .animate(CurvedAnimation(parent: _cartAnim, curve: Curves.easeOutCubic));
    _loadProducts();
  }

  @override
  void dispose() { _cartAnim.dispose(); super.dispose(); }

  Future<void> _loadProducts() async {
    setState(() { _loading = true; _error = null; });
    try {
      final products = await _BrazeCatalogService.fetchProducts();
      setState(() { _products = products; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  int    get _count => _cart.values.fold(0,   (s, i) => s + i.qty);
  double get _total => _cart.values.fold(0.0, (s, i) => s + i.subtotal);

  void _add(Product p) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_cart.containsKey(p.id)) _cart[p.id]!.qty++;
      else _cart[p.id] = CartItem(product: p);
    });
    _Ev.addToCart(p);
    widget.onAddToCart({'name': p.name, 'price': p.price, 'id': p.id});
    _snack('${p.name} added to cart', Icons.check_circle_rounded);
  }

  void _dec(String id) {
    final item = _cart[id]; if (item == null) return;
    HapticFeedback.lightImpact();
    setState(() { if (item.qty > 1) item.qty--; else _cart.remove(id); });
    _Ev.removeFromCart(item.product);
  }

  void _checkout() {
    if (_cart.isEmpty) return;
    HapticFeedback.mediumImpact();
    final n = _count; final t = _total;
    _Ev.checkoutStarted(n, t);
    _toggleCart();
    _orderDialog(n, t);
  }

  void _toggleCart() {
    setState(() => _cartOpen = !_cartOpen);
    if (_cartOpen) _cartAnim.forward(); else _cartAnim.reverse();
  }

  void _snack(String msg, IconData icon) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Row(children: [Icon(icon, color: Colors.white, size: 18), const SizedBox(width: 8), Text(msg)]),
      backgroundColor: _primary, behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      duration: const Duration(seconds: 2)));
  }

  void _orderDialog(int n, double t) {
    final id = 'ORD-${Random().nextInt(90000) + 10000}';

    // Snapshot cart and original quantities BEFORE dialog closes
    final purchasedItems = Map<String, CartItem>.from(_cart);
    final originalQuantities = <String, int>{};
    for (final entry in purchasedItems.entries) {
      final idx = _products.indexWhere((p) => p.id == entry.key);
      if (idx != -1) originalQuantities[entry.key] = _products[idx].quantity;
    }

    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Row(children: [
        Icon(Icons.celebration_rounded, color: _primary),
        SizedBox(width: 10),
        Text('Order Confirmed!'),
      ]),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('#$id', style: const TextStyle(fontWeight: FontWeight.w700, color: _primary)),
        const SizedBox(height: 6),
        Text('$n item${n != 1 ? 's' : ''} · \$${t.toStringAsFixed(2)}',
            style: const TextStyle(color: _textMid)),
        const SizedBox(height: 14),
        const Text('Thank you for your purchase! 🎉'),
      ]),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);

            // 1. Fire Braze custom events
            _Ev.orderCompleted(id, n, t);
            for (final entry in purchasedItems.entries) {
              _Ev.itemPurchased(
                orderId:  id,
                itemId:   entry.key,
                itemName: entry.value.product.name,
                category: entry.value.product.category,
                price:    entry.value.product.price,
                qty:      entry.value.qty,
              );

              // Native Braze purchase log — shows in user profile Purchases tab
              braze.logPurchase(
                entry.key,
                'USD',
                entry.value.product.price,
                entry.value.qty,
                properties: {
                  'name':     entry.value.product.name,
                  'category': entry.value.product.category,
                  'order_id': id,
                },
              );
            }

            // 2. PATCH catalog to decrement quantity
            for (final entry in purchasedItems.entries) {
              final originalQty = originalQuantities[entry.key];
              if (originalQty != null) {
                _BrazeCatalogService.decrementQuantity(
                  itemId: entry.key,
                  currentQuantity: originalQty,
                  soldQty: entry.value.qty,
                );
              }
            }

            // 3. Clear cart and re-fetch from catalog
            setState(() { _cart.clear(); });
            _loadProducts();

            widget.onCheckout();
          },
          style: TextButton.styleFrom(foregroundColor: _primary),
          child: const Text('Done'),
        ),
      ],
    ));
  }

  Color _catColor(String c) {
    switch (c.toLowerCase()) {
      case 'footwear': return const Color(0xFFFF6B35);
      case 'bags':     return const Color(0xFF16A34A);
      default:         return const Color(0xFF2563EB);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Stack(children: [
        SafeArea(child: Column(children: [_header(), Expanded(child: _body())])),
        if (_cartOpen) ...[
          GestureDetector(onTap: _toggleCart, child: Container(color: Colors.black.withOpacity(0.45))),
          Align(alignment: Alignment.bottomCenter,
            child: SlideTransition(position: _cartSlide, child: _cartPanel())),
        ],
      ]),
    );
  }

  Widget _header() => Container(
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
    decoration: const BoxDecoration(color: _surface, border: Border(bottom: BorderSide(color: _border))),
    child: Row(children: [
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Shop', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: _textDark, letterSpacing: -0.8)),
        Text('${_products.length} products', style: const TextStyle(fontSize: 13, color: _textMid)),
      ]),
      const Spacer(),
      GestureDetector(
        onTap: _count > 0 ? _toggleCart : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: _count > 0 ? _primary : _border,
            borderRadius: BorderRadius.circular(14)),
          child: Row(children: [
            Icon(Icons.shopping_bag_rounded,
              color: _count > 0 ? Colors.white : _textMid, size: 20),
            if (_count > 0) ...[
              const SizedBox(width: 6),
              Text('$_count', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ]))),
    ]));

  Widget _body() {
    if (_loading) return const Center(child: CircularProgressIndicator(color: _primary));
    if (_error != null) return Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.wifi_off_rounded, size: 48, color: _border),
        const SizedBox(height: 12),
        Text('Could not load products.\n$_error',
          textAlign: TextAlign.center, style: const TextStyle(color: _textMid)),
        const SizedBox(height: 16),
        ElevatedButton(onPressed: _loadProducts,
          style: ElevatedButton.styleFrom(backgroundColor: _primary, foregroundColor: Colors.white),
          child: const Text('Retry')),
      ])));
    return RefreshIndicator(
      color: _primary,
      onRefresh: _loadProducts,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        itemCount: _products.length,
        itemBuilder: (_, i) {
          final p = _products[i];
          return _ProductCard(
            product: p,
            cartQty: _cart[p.id]?.qty ?? 0,
            onAdd: () => _add(p),
            onDec: () => _dec(p.id),
            onView: () => _Ev.productViewed(p),
            onNotify: () {
              _Ev.backInStockRequested(p);
              _snack('We\'ll notify you when ${p.name} is back!', Icons.notifications_active_rounded);
            },
            catColor: _catColor(p.category));
        }));
  }

  Widget _cartPanel() => Container(
    constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
    decoration: const BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    child: Column(children: [
      Container(margin: const EdgeInsets.only(top: 12), width: 40, height: 4,
        decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(4))),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Row(children: [
          const Text('Your Cart', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _textDark)),
          const Spacer(),
          if (_cart.isNotEmpty) TextButton(
            onPressed: () => setState(() => _cart.clear()),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
            child: const Text('Clear')),
        ])),
      const Divider(height: 1, color: _border),
      Expanded(child: _cart.isEmpty
        ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.shopping_bag_outlined, size: 56, color: _border),
            SizedBox(height: 12),
            Text('Your cart is empty', style: TextStyle(color: _textMid))]))
        : ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: _cart.values.map((item) => _CartTile(
              item: item,
              onAdd: () => _add(item.product),
              onDec: () => _dec(item.product.id))).toList())),
      Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: const BoxDecoration(border: Border(top: BorderSide(color: _border))),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textDark)),
            Text('\$${_total.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _primary)),
          ]),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, height: 52,
            child: ElevatedButton(
              onPressed: _cart.isEmpty ? null : _checkout,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _border,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
              child: const Text('Checkout',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)))),
        ])),
    ]));
}

// ─────────────────────────────────────────────────────────────────────────────
// PRODUCT CARD
// ─────────────────────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final Product product;
  final int cartQty;
  final VoidCallback onAdd, onDec, onView, onNotify;
  final Color catColor;

  static const _primary    = Color(0xFF3F3EFF);
  static const _softPurple = Color(0xFFEEEDFF);
  static const _textDark   = Color(0xFF0D0D1A);
  static const _textMid    = Color(0xFF6B7280);

  const _ProductCard({
    required this.product,
    required this.cartQty,
    required this.onAdd,
    required this.onDec,
    required this.onView,
    required this.onNotify,
    required this.catColor,
  });

  @override
  Widget build(BuildContext context) {
    final inCart     = cartQty > 0;
    final outOfStock = product.quantity == 0;
    return GestureDetector(
      onTap: onView,
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 14,
            offset: const Offset(0, 4))]),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
            child: SizedBox(width: 110, height: 140,
              child: product.imageUrl.isNotEmpty
                ? Image.network(product.imageUrl, fit: BoxFit.cover,
                    loadingBuilder: (_, child, prog) => prog == null ? child
                      : Container(color: _softPurple,
                          child: const Center(child: CircularProgressIndicator(strokeWidth: 2, color: _primary))),
                    errorBuilder: (_, __, ___) => _Fallback(cat: product.category))
                : _Fallback(cat: product.category))),
          Expanded(child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: catColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(6)),
                child: Text(product.category,
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: catColor))),
              const SizedBox(height: 6),
              Text(product.name,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _textDark, height: 1.2),
                maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Text(product.description,
                style: const TextStyle(fontSize: 12, color: _textMid, height: 1.45),
                maxLines: 2, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 10),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('\$${product.price.toStringAsFixed(2)}',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: _primary)),
                outOfStock
                  ? GestureDetector(
                      onTap: onNotify,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.red.shade200)),
                        child: Text('Out of Stock',
                          style: TextStyle(fontSize: 12, color: Colors.red.shade400, fontWeight: FontWeight.w600))))
                  : inCart
                    ? _Stepper(qty: cartQty, onAdd: onAdd, onDec: onDec)
                    : GestureDetector(onTap: onAdd,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _primary,
                            borderRadius: BorderRadius.circular(10)),
                          child: const Text('Add',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)))),
              ]),
              if (!outOfStock && product.quantity <= 5)
                Padding(padding: const EdgeInsets.only(top: 6),
                  child: Text('Only ${product.quantity} left!',
                    style: TextStyle(fontSize: 11, color: Colors.orange.shade700, fontWeight: FontWeight.w600))),
            ])))
        ])));
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// STEPPER
// ─────────────────────────────────────────────────────────────────────────────

class _Stepper extends StatelessWidget {
  final int qty;
  final VoidCallback onAdd, onDec;

  static const _primary    = Color(0xFF3F3EFF);
  static const _softPurple = Color(0xFFEEEDFF);

  const _Stepper({required this.qty, required this.onAdd, required this.onDec});

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color: _softPurple, borderRadius: BorderRadius.circular(10)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      GestureDetector(onTap: onDec,
        child: const Padding(padding: EdgeInsets.all(7),
          child: Icon(Icons.remove, size: 16, color: _primary))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Text('$qty',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _primary))),
      GestureDetector(onTap: onAdd,
        child: const Padding(padding: EdgeInsets.all(7),
          child: Icon(Icons.add, size: 16, color: _primary))),
    ]));
}

// ─────────────────────────────────────────────────────────────────────────────
// FALLBACK IMAGE
// ─────────────────────────────────────────────────────────────────────────────

class _Fallback extends StatelessWidget {
  final String cat;
  const _Fallback({required this.cat});

  IconData _icon() {
    switch (cat.toLowerCase()) {
      case 'footwear': return Icons.directions_run_rounded;
      case 'bags':     return Icons.backpack_rounded;
      default:         return Icons.devices_rounded;
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFFEEEDFF),
    child: Center(child: Icon(_icon(), size: 40, color: const Color(0xFF3F3EFF))));
}

// ─────────────────────────────────────────────────────────────────────────────
// CART TILE
// ─────────────────────────────────────────────────────────────────────────────

class _CartTile extends StatelessWidget {
  final CartItem item;
  final VoidCallback onAdd, onDec;

  static const _primary  = Color(0xFF3F3EFF);
  static const _textDark = Color(0xFF0D0D1A);
  static const _textMid  = Color(0xFF6B7280);
  static const _border   = Color(0xFFEAECF0);

  const _CartTile({required this.item, required this.onAdd, required this.onDec});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F8FC),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: _border)),
    child: Row(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(width: 52, height: 52,
          child: item.product.imageUrl.isNotEmpty
            ? Image.network(item.product.imageUrl, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _Fallback(cat: item.product.category))
            : _Fallback(cat: item.product.category))),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(item.product.name,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: _textDark),
          maxLines: 1, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text('\$${item.product.price.toStringAsFixed(2)} each',
          style: const TextStyle(fontSize: 12, color: _textMid)),
      ])),
      _Stepper(qty: item.qty, onAdd: onAdd, onDec: onDec),
      const SizedBox(width: 10),
      SizedBox(width: 62,
        child: Text('\$${item.subtotal.toStringAsFixed(2)}',
          textAlign: TextAlign.right,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _primary))),
    ]));
}