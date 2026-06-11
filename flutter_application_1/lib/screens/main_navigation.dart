import 'package:flutter/material.dart';
import 'home_screen.dart';
import 'shop_screen.dart';
import 'inbox_screen.dart';
import 'profile_screen.dart';
import 'login_screen.dart';

class MainNavigation extends StatefulWidget {
 final String userEmail;

 const MainNavigation({
 super.key,
 required this.userEmail,
 });

 @override
 State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
 int _selectedIndex = 0;
 final List<Map<String, dynamic>> _cart = [];

 void _addToCart(Map<String, dynamic> product) {
 setState(() {
 _cart.add(product);
 });

 ScaffoldMessenger.of(context).showSnackBar(
 SnackBar(
 behavior: SnackBarBehavior.floating,
 content: Text('${product['name']} added to cart'),
 ),
 );
 }

 void _checkout() {
 setState(() {
 _cart.clear();
 });

 ScaffoldMessenger.of(context).showSnackBar(
 const SnackBar(
 behavior: SnackBarBehavior.floating,
 content: Text('Checkout complete'),
 ),
 );
 }

void _logout() {
 Navigator.pushAndRemoveUntil(
 context,
 MaterialPageRoute(builder: (_) => const LoginScreen()),
 (route) => false,
 );
}

 @override
 Widget build(BuildContext context) {
 final screens = [
 HomeScreen(userEmail: widget.userEmail),
 ShopScreen(
 cart: _cart,
 onAddToCart: _addToCart,
 onCheckout: _checkout,
 ),
 const InboxScreen(),
 ProfileScreen(
 userEmail: widget.userEmail,
 onLogout: _logout,
 ),
 ];

 return Scaffold(
 body: screens[_selectedIndex],
 bottomNavigationBar: NavigationBar(
 selectedIndex: _selectedIndex,
 onDestinationSelected: (index) {
 setState(() {
 _selectedIndex = index;
 });
 },
 height: 72,
 destinations: const [
 NavigationDestination(
 icon: Icon(Icons.home_outlined),
 selectedIcon: Icon(Icons.home),
 label: 'Home',
 ),
 NavigationDestination(
 icon: Icon(Icons.shopping_bag_outlined),
 selectedIcon: Icon(Icons.shopping_bag),
 label: 'Shop',
 ),
 NavigationDestination(
 icon: Icon(Icons.inbox_outlined),
 selectedIcon: Icon(Icons.inbox),
 label: 'Inbox',
 ),
 NavigationDestination(
 icon: Icon(Icons.person_outline),
 selectedIcon: Icon(Icons.person),
 label: 'Profile',
 ),
 ],
 ),
 );
 }
}