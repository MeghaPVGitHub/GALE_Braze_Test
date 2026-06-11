import 'package:flutter/material.dart';
import '../main.dart';
import 'auth_page.dart';
import 'home_page.dart';
import 'inbox_page.dart';
import 'cart_page.dart';
import 'profile_page.dart';

class MainPage extends StatefulWidget {
 final String email;
 const MainPage({super.key, required this.email});

 @override
 State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
 int _index = 0;

 @override
 Widget build(BuildContext context) {
 final pages = [
 const HomePage(),
 const InboxPage(),
 const CartPage(),
 ProfilePage(email: widget.email),
 ];
 const titles = ['Home', 'Inbox', 'Shop', 'Profile'];

 return Scaffold(
 appBar: AppBar(
 title: Text(titles[_index]),
 actions: [
 IconButton(
 icon: const Icon(Icons.logout),
 onPressed: () {
 braze.changeUser('anon-${DateTime.now().millisecondsSinceEpoch}');
 Navigator.pushReplacement(
 context,
 MaterialPageRoute(builder: (_) => const AuthPage()),
 );
 },
 ),
 ],
 ),
 body: pages[_index],
 bottomNavigationBar: BottomNavigationBar(
 currentIndex: _index,
 onTap: (i) => setState(() => _index = i),
 type: BottomNavigationBarType.fixed,
 items: const [
 BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
 BottomNavigationBarItem(icon: Icon(Icons.mail), label: 'Inbox'),
 BottomNavigationBarItem(icon: Icon(Icons.shopping_cart), label: 'Shop'),
 BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
 ],
 ),
 );
 }
}