import 'package:flutter/material.dart';

class FallbackImage extends StatelessWidget {
 final String cat;
 const FallbackImage({super.key, required this.cat});

 IconData _icon() {
 switch (cat.toLowerCase()) {
 case 'footwear': return Icons.directions_run_rounded;
 case 'bags': return Icons.backpack_rounded;
 default: return Icons.devices_rounded;
 }
 }

 @override
 Widget build(BuildContext context) => Container(
 color: const Color(0xFFEEEDFF),
 child: Center(child: Icon(_icon(), size: 40, color: const Color(0xFF3F3EFF))),
 );
}