import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../main.dart';
import '../models/product.dart';

class BrazeCatalogService {
 static Future<List<Product>> fetchProducts() async {
 final uri = Uri.parse('$brazeRestEndpoint/catalogs/$catalogName/items');
 final response = await http.get(uri, headers: {
 'Authorization': 'Bearer $brazeApiKey',
 'Content-Type': 'application/json',
 });
 if (response.statusCode == 200) {
 final body = jsonDecode(response.body) as Map<String, dynamic>;
 final items = (body['items'] as List<dynamic>? ?? []);
 return items
 .map((e) => Product.fromBrazeJson(e as Map<String, dynamic>))
 .toList();
 }
 throw Exception('Catalog fetch failed: ${response.statusCode}');
 }

 static Future<void> decrementQuantity({
 required String itemId,
 required int currentQuantity,
 required int soldQty,
 }) async {
 final newQty = (currentQuantity - soldQty).clamp(0, 999999);
 final uri = Uri.parse(
 '$brazeRestEndpoint/catalogs/$catalogName/items/$itemId');
 final response = await http.patch(
 uri,
 headers: {
 'Authorization': 'Bearer $brazeApiKey',
 'Content-Type': 'application/json',
 },
 body: jsonEncode({
 'items': [{'quantity': newQty}]
 }),
 );
 if (response.statusCode != 200 && response.statusCode != 202) {
 debugPrint('❌ Catalog PATCH failed: ${response.statusCode}');
 } else {
 debugPrint('✅ Catalog updated: $itemId → $newQty');
 }
 }
}