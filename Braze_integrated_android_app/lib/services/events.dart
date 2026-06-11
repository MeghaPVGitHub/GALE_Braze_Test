import '../main.dart';
import '../models/product.dart';

class BrazeEvents {
 static void addToCart(Product p) =>
 braze.logCustomEvent('add_to_cart', properties: {
 'product_id': p.id,
 'product_name': p.name,
 'price': p.price,
 'category': p.category,
 });

 static void removeFromCart(Product p) =>
 braze.logCustomEvent('remove_from_cart', properties: {
 'product_id': p.id,
 'product_name': p.name,
 'price': p.price,
 });

 static void checkoutStarted(int n, double t) =>
 braze.logCustomEvent('checkout_started', properties: {
 'item_count': n,
 'total_amount': t,
 });

 static void orderCompleted(String id, int n, double t) =>
 braze.logCustomEvent('order_completed', properties: {
 'order_id': id,
 'item_count': n,
 'total_amount': t,
 });

 static void itemPurchased({
 required String orderId,
 required String itemId,
 required String itemName,
 required String category,
 required double price,
 required int qty,
 }) =>
 braze.logCustomEvent('item_purchased', properties: {
 'order_id': orderId,
 'item_id': itemId,
 'item_name': itemName,
 'category': category,
 'price': price,
 'quantity': qty,
 'catalog': 'products',
 });

 static void backInStockRequested(Product p) =>
 braze.logCustomEvent('back_in_stock_requested', properties: {
 'item_id': p.id,
 'item_name': p.name,
 'category': p.category,
 'catalog': 'products',
 });

 static void productViewed(Product p) =>
 braze.logCustomEvent('product_viewed', properties: {
 'product_id': p.id,
 'product_name': p.name,
 'category': p.category,
 });
}