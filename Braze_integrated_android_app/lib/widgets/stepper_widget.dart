import 'package:flutter/material.dart';

class StepperWidget extends StatelessWidget {
 final int qty;
 final VoidCallback onAdd, onDec;

 static const _primary = Color(0xFF3F3EFF);
 static const _softPurple = Color(0xFFEEEDFF);

 const StepperWidget({
 super.key,
 required this.qty,
 required this.onAdd,
 required this.onDec,
 });

 @override
 Widget build(BuildContext context) => Container(
 decoration: BoxDecoration(
 color: _softPurple, borderRadius: BorderRadius.circular(10)),
 child: Row(mainAxisSize: MainAxisSize.min, children: [
 GestureDetector(
 onTap: onDec,
 child: const Padding(
 padding: EdgeInsets.all(7),
 child: Icon(Icons.remove, size: 16, color: _primary))),
 Padding(
 padding: const EdgeInsets.symmetric(horizontal: 10),
 child: Text('$qty',
 style: const TextStyle(
 fontWeight: FontWeight.w800,
 fontSize: 14,
 color: _primary))),
 GestureDetector(
 onTap: onAdd,
 child: const Padding(
 padding: EdgeInsets.all(7),
 child: Icon(Icons.add, size: 16, color: _primary))),
 ]),
 );
}