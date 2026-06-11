import 'package:flutter/material.dart';
import '../models/product.dart';
import 'stepper_widget.dart';
import 'fallback_image.dart';

class ProductCard extends StatelessWidget {
 final Product product;
 final int cartQty;
 final Color catColor;
 final VoidCallback onAdd, onDec, onView, onNotify;

 static const _primary = Color(0xFF3F3EFF);
 static const _softPurple = Color(0xFFEEEDFF);
 static const _textDark = Color(0xFF0D0D1A);
 static const _textMid = Color(0xFF6B7280);

 const ProductCard({
 super.key,
 required this.product,
 required this.cartQty,
 required this.catColor,
 required this.onAdd,
 required this.onDec,
 required this.onView,
 required this.onNotify,
 });

 @override
 Widget build(BuildContext context) {
 final inCart = cartQty > 0;
 final outOfStock = product.quantity == 0;

 return GestureDetector(
 onTap: onView,
 child: Container(
 margin: const EdgeInsets.only(bottom: 14),
 decoration: BoxDecoration(
 color: Colors.white,
 borderRadius: BorderRadius.circular(20),
 boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05),
 blurRadius: 14, offset: const Offset(0, 4))],
 ),
 child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
 ClipRRect(
 borderRadius: const BorderRadius.horizontal(left: Radius.circular(20)),
 child: SizedBox(
 width: 110, height: 140,
 child: product.imageUrl.isNotEmpty
 ? Image.network(product.imageUrl, fit: BoxFit.cover,
 loadingBuilder: (_, child, prog) => prog == null ? child :
 Container(color: _softPurple, child: const Center(
 child: CircularProgressIndicator(strokeWidth: 2, color: _primary))),
 errorBuilder: (_, __, ___) => FallbackImage(cat: product.category))
 : FallbackImage(cat: product.category),
 ),
 ),
 Expanded(
 child: Padding(
 padding: const EdgeInsets.all(14),
 child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
 Container(
 padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
 decoration: BoxDecoration(
 color: catColor.withOpacity(0.12),
 borderRadius: BorderRadius.circular(6),
 ),
 child: Text(product.category, style: TextStyle(fontSize: 11,
 fontWeight: FontWeight.w600, color: catColor)),
 ),
 const SizedBox(height: 6),
 Text(product.name, style: const TextStyle(fontSize: 15,
 fontWeight: FontWeight.w700, color: _textDark, height: 1.2),
 maxLines: 1, overflow: TextOverflow.ellipsis),
 const SizedBox(height: 4),
 Text(product.description, style: const TextStyle(fontSize: 12,
 color: _textMid, height: 1.45),
 maxLines: 2, overflow: TextOverflow.ellipsis),
 const SizedBox(height: 10),
 Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
 Text('\$${product.price.toStringAsFixed(2)}',
 style: const TextStyle(fontSize: 17,
 fontWeight: FontWeight.w800, color: _primary)),
 if (outOfStock)
 GestureDetector(
 onTap: onNotify,
 child: Container(
 padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
 decoration: BoxDecoration(
 color: Colors.red.shade50,
 borderRadius: BorderRadius.circular(10),
 border: Border.all(color: Colors.red.shade200),
 ),
 child: Text('Notify me', style: TextStyle(fontSize: 12,
 color: Colors.red.shade400, fontWeight: FontWeight.w600)),
 ),
 )
 else if (inCart)
 StepperWidget(qty: cartQty, onAdd: onAdd, onDec: onDec)
 else
 GestureDetector(
 onTap: onAdd,
 child: Container(
 padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
 decoration: BoxDecoration(color: _primary,
 borderRadius: BorderRadius.circular(10)),
 child: const Text('Add', style: TextStyle(color: Colors.white,
 fontWeight: FontWeight.w700, fontSize: 13)),
 ),
 ),
 ]),
 if (!outOfStock && product.quantity <= 5)
 Padding(
 padding: const EdgeInsets.only(top: 6),
 child: Text('Only ${product.quantity} left!',
 style: TextStyle(fontSize: 11, color: Colors.orange.shade700,
 fontWeight: FontWeight.w600)),
 ),
 ]),
 ),
 ),
 ]),
 ),
 );
 }
}