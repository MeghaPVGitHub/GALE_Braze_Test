import 'package:flutter/material.dart';
import '../models/cart_item.dart';
import 'stepper_widget.dart';
import 'fallback_image.dart';

class CartTile extends StatelessWidget {
 final CartItem item;
 final VoidCallback onAdd, onDec;

 static const _primary = Color(0xFF3F3EFF);
 static const _textDark = Color(0xFF0D0D1A);
 static const _textMid = Color(0xFF6B7280);
 static const _border = Color(0xFFEAECF0);

 const CartTile({super.key, required this.item, required this.onAdd, required this.onDec});

 @override
 Widget build(BuildContext context) => Container(
 margin: const EdgeInsets.only(bottom: 12),
 padding: const EdgeInsets.all(12),
 decoration: BoxDecoration(
 color: const Color(0xFFF7F8FC),
 borderRadius: BorderRadius.circular(14),
 border: Border.all(color: _border),
 ),
 child: Row(children: [
 ClipRRect(
 borderRadius: BorderRadius.circular(10),
 child: SizedBox(
 width: 52, height: 52,
 child: item.product.imageUrl.isNotEmpty
 ? Image.network(item.product.imageUrl, fit: BoxFit.cover,
 errorBuilder: (_, __, ___) => FallbackImage(cat: item.product.category))
 : FallbackImage(cat: item.product.category),
 ),
 ),
 const SizedBox(width: 12),
 Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
 Text(item.product.name, style: const TextStyle(fontWeight: FontWeight.w700,
 fontSize: 14, color: _textDark), maxLines: 1, overflow: TextOverflow.ellipsis),
 const SizedBox(height: 2),
 Text('\$${item.product.price.toStringAsFixed(2)} each',
 style: const TextStyle(fontSize: 12, color: _textMid)),
 ])),
 StepperWidget(qty: item.qty, onAdd: onAdd, onDec: onDec),
 const SizedBox(width: 10),
 SizedBox(
 width: 62,
 child: Text('\$${item.subtotal.toStringAsFixed(2)}',
 textAlign: TextAlign.right,
 style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: _primary)),
 ),
 ]),
 );
}