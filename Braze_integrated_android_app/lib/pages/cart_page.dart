import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/product.dart';
import '../models/cart_item.dart';
import '../services/catalog_services.dart';
import '../services/events.dart';
import '../widgets/product_card.dart';
import '../widgets/cart_title.dart';

class CartPage extends StatefulWidget {
 const CartPage({super.key});

 @override
 State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> with SingleTickerProviderStateMixin {
 static const _bg = Color(0xFFF7F8FC);
 static const _surface = Colors.white;
 static const _primary = Color(0xFF3F3EFF);
 static const _softPurple = Color(0xFFEEEDFF);
 static const _textDark = Color(0xFF0D0D1A);
 static const _textMid = Color(0xFF6B7280);
 static const _border = Color(0xFFEAECF0);

 List<Product> _products = [];
 final Map<String, CartItem> _cart = {};
 bool _loading = true;
 String? _error;
 bool _cartOpen = false;

 late AnimationController _cartAnim;
 late Animation<Offset> _cartSlide;

 @override
 void initState() {
 super.initState();
 _cartAnim = AnimationController(
 vsync: this, duration: const Duration(milliseconds: 360));
 _cartSlide = Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
 .animate(CurvedAnimation(parent: _cartAnim, curve: Curves.easeOutCubic));
 _loadProducts();
 }

 @override
 void dispose() {
 _cartAnim.dispose();
 super.dispose();
 }

 int get _count => _cart.values.fold(0, (s, i) => s + i.qty);
 double get _total => _cart.values.fold(0.0, (s, i) => s + i.subtotal);

 Future<void> _loadProducts() async {
 setState(() { _loading = true; _error = null; });
 try {
 final products = await BrazeCatalogService.fetchProducts();
 setState(() { _products = products; _loading = false; });
 } catch (e) {
 setState(() { _error = e.toString(); _loading = false; });
 }
 }

 void _add(Product p) {
 HapticFeedback.lightImpact();
 setState(() {
 if (_cart.containsKey(p.id)) _cart[p.id]!.qty++;
 else _cart[p.id] = CartItem(product: p);
 });
 BrazeEvents.addToCart(p);
 _snack('${p.name} added to cart', Icons.check_circle_rounded);
 }

 void _dec(String id) {
 final item = _cart[id];
 if (item == null) return;
 HapticFeedback.lightImpact();
 setState(() {
 if (item.qty > 1) item.qty--;
 else _cart.remove(id);
 });
 BrazeEvents.removeFromCart(item.product);
 }

 void _toggleCart() {
 setState(() => _cartOpen = !_cartOpen);
 if (_cartOpen) _cartAnim.forward(); else _cartAnim.reverse();
 }

 void _snack(String msg, IconData icon) {
 ScaffoldMessenger.of(context).clearSnackBars();
 ScaffoldMessenger.of(context).showSnackBar(SnackBar(
 content: Row(children: [
 Icon(icon, color: Colors.white, size: 18),
 const SizedBox(width: 8),
 Text(msg),
 ]),
 backgroundColor: _primary,
 behavior: SnackBarBehavior.floating,
 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
 duration: const Duration(seconds: 2),
 ));
 }

 void _checkout() {
 if (_cart.isEmpty) return;
 HapticFeedback.mediumImpact();
 final n = _count;
 final t = _total;
 BrazeEvents.checkoutStarted(n, t);
 _toggleCart();
 _orderDialog(n, t);
 }

 void _orderDialog(int n, double t) {
 final orderId = 'ORD-${Random().nextInt(90000) + 10000}';
 final purchasedItems = Map<String, CartItem>.from(_cart);
 final originalQuantities = <String, int>{};
 for (final entry in purchasedItems.entries) {
 final idx = _products.indexWhere((p) => p.id == entry.key);
 if (idx != -1) originalQuantities[entry.key] = _products[idx].quantity;
 }

 showDialog(
 context: context,
 builder: (ctx) => AlertDialog(
 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
 title: const Row(children: [
 Icon(Icons.celebration_rounded, color: _primary),
 SizedBox(width: 10),
 Text('Order Confirmed!'),
 ]),
 content: Column(
 mainAxisSize: MainAxisSize.min,
 crossAxisAlignment: CrossAxisAlignment.start,
 children: [
 Text('#$orderId',
 style: const TextStyle(fontWeight: FontWeight.w700, color: _primary)),
 const SizedBox(height: 6),
 Text('$n item${n != 1 ? 's' : ''} · \$${t.toStringAsFixed(2)}',
 style: const TextStyle(color: _textMid)),
 const SizedBox(height: 14),
 const Text('Thank you for your purchase! 🎉'),
 ],
 ),
 actions: [
 TextButton(
 style: TextButton.styleFrom(foregroundColor: _primary),
 onPressed: () {
 Navigator.pop(ctx);
 BrazeEvents.orderCompleted(orderId, n, t);
 for (final entry in purchasedItems.entries) {
 BrazeEvents.itemPurchased(
 orderId: orderId,
 itemId: entry.key,
 itemName: entry.value.product.name,
 category: entry.value.product.category,
 price: entry.value.product.price,
 qty: entry.value.qty,
 );
 }
 for (final entry in purchasedItems.entries) {
 final origQty = originalQuantities[entry.key];
 if (origQty != null) {
 BrazeCatalogService.decrementQuantity(
 itemId: entry.key,
 currentQuantity: origQty,
 soldQty: entry.value.qty,
 );
 }
 }
 setState(() => _cart.clear());
 _loadProducts();
 },
 child: const Text('Done'),
 ),
 ],
 ),
 );
 }

 Color _catColor(String c) {
 switch (c.toLowerCase()) {
 case 'footwear': return const Color(0xFFFF6B35);
 case 'bags': return const Color(0xFF16A34A);
 default: return const Color(0xFF2563EB);
 }
 }

 @override
 Widget build(BuildContext context) {
 return Scaffold(
 backgroundColor: _bg,
 body: Stack(children: [
 SafeArea(child: Column(children: [
 _buildHeader(),
 Expanded(child: _buildBody()),
 ])),
 if (_cartOpen) ...[
 GestureDetector(
 onTap: _toggleCart,
 child: Container(color: Colors.black.withOpacity(0.45))),
 Align(
 alignment: Alignment.bottomCenter,
 child: SlideTransition(position: _cartSlide, child: _buildCartPanel()),
 ),
 ],
 ]),
 );
 }

 Widget _buildHeader() => Container(
 padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
 decoration: const BoxDecoration(
 color: _surface,
 border: Border(bottom: BorderSide(color: _border))),
 child: Row(children: [
 Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
 const Text('Shop',
 style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800,
 color: _textDark, letterSpacing: -0.8)),
 Text('${_products.length} products',
 style: const TextStyle(fontSize: 13, color: _textMid)),
 ]),
 const Spacer(),
 GestureDetector(
 onTap: _count > 0 ? _toggleCart : null,
 child: AnimatedContainer(
 duration: const Duration(milliseconds: 200),
 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
 decoration: BoxDecoration(
 color: _count > 0 ? _primary : _border,
 borderRadius: BorderRadius.circular(14),
 ),
 child: Row(children: [
 Icon(Icons.shopping_bag_rounded,
 color: _count > 0 ? Colors.white : _textMid, size: 20),
 if (_count > 0) ...[
 const SizedBox(width: 6),
 Text('$_count',
 style: const TextStyle(color: Colors.white,
 fontWeight: FontWeight.w700, fontSize: 14)),
 ],
 ]),
 ),
 ),
 ]),
 );

 Widget _buildBody() {
 if (_loading) return const Center(child: CircularProgressIndicator(color: _primary));
 if (_error != null) {
 return Center(
 child: Padding(
 padding: const EdgeInsets.all(24),
 child: Column(mainAxisSize: MainAxisSize.min, children: [
 const Icon(Icons.wifi_off_rounded, size: 48, color: _border),
 const SizedBox(height: 12),
 Text('Could not load products.\n$_error',
 textAlign: TextAlign.center,
 style: const TextStyle(color: _textMid)),
 const SizedBox(height: 16),
 ElevatedButton(
 onPressed: _loadProducts,
 style: ElevatedButton.styleFrom(
 backgroundColor: _primary, foregroundColor: Colors.white),
 child: const Text('Retry'),
 ),
 ]),
 ),
 );
 }
 return RefreshIndicator(
 color: _primary,
 onRefresh: _loadProducts,
 child: ListView.builder(
 padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
 itemCount: _products.length,
 itemBuilder: (_, i) {
 final p = _products[i];
 return ProductCard(
 product: p,
 cartQty: _cart[p.id]?.qty ?? 0,
 catColor: _catColor(p.category),
 onAdd: () => _add(p),
 onDec: () => _dec(p.id),
 onView: () => BrazeEvents.productViewed(p),
 onNotify: () {
 BrazeEvents.backInStockRequested(p);
 _snack("We'll notify you when ${p.name} is back!",
 Icons.notifications_active_rounded);
 },
 );
 },
 ),
 );
 }

 Widget _buildCartPanel() => Container(
 constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
 decoration: const BoxDecoration(
 color: _surface,
 borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
 ),
 child: Column(children: [
 Container(
 margin: const EdgeInsets.only(top: 12),
 width: 40, height: 4,
 decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(4))),
 Padding(
 padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
 child: Row(children: [
 const Text('Your Cart',
 style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: _textDark)),
 const Spacer(),
 if (_cart.isNotEmpty)
 TextButton(
 onPressed: () => setState(() => _cart.clear()),
 style: TextButton.styleFrom(foregroundColor: Colors.red.shade400),
 child: const Text('Clear'),
 ),
 ]),
 ),
 const Divider(height: 1, color: _border),
 Expanded(
 child: _cart.isEmpty
 ? const Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
 Icon(Icons.shopping_bag_outlined, size: 56, color: _border),
 SizedBox(height: 12),
 Text('Your cart is empty', style: TextStyle(color: _textMid)),
 ]))
 : ListView(
 padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
 children: _cart.values.map((item) => CartTile(
 item: item,
 onAdd: () => _add(item.product),
 onDec: () => _dec(item.product.id),
 )).toList(),
 ),
 ),
 Container(
 padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
 decoration: const BoxDecoration(border: Border(top: BorderSide(color: _border))),
 child: Column(children: [
 Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
 const Text('Total',
 style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textDark)),
 Text('\$${_total.toStringAsFixed(2)}',
 style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _primary)),
 ]),
 const SizedBox(height: 14),
 SizedBox(
 width: double.infinity, height: 52,
 child: ElevatedButton(
 onPressed: _cart.isEmpty ? null : _checkout,
 style: ElevatedButton.styleFrom(
 backgroundColor: _primary,
 foregroundColor: Colors.white,
 disabledBackgroundColor: _border,
 elevation: 0,
 shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
 ),
 child: const Text('Checkout',
 style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
 ),
 ),
 ]),
 ),
 ]),
 );
}