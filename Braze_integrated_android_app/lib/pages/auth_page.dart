import 'package:flutter/material.dart';
import '../main.dart';
import 'main_page.dart';

class AuthPage extends StatefulWidget {
 const AuthPage({super.key});

 @override
 State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
 final _email = TextEditingController();
 bool _isLogin = true;

 void _submit() {
 final user = _email.text.trim();
 if (user.isEmpty) return;
 braze.changeUser(user);
 braze.setEmail(user);
 braze.logCustomEvent(_isLogin ? 'user_logged_in' : 'user_signed_up');
 Navigator.pushReplacement(
 context,
 MaterialPageRoute(builder: (_) => MainPage(email: user)),
 );
 }

 @override
 Widget build(BuildContext context) {
 return Scaffold(
 body: Padding(
 padding: const EdgeInsets.all(24),
 child: Column(
 mainAxisAlignment: MainAxisAlignment.center,
 children: [
 TextField(
 controller: _email,
 decoration: const InputDecoration(
 hintText: 'Email',
 border: OutlineInputBorder(),
 ),
 ),
 const SizedBox(height: 20),
 ElevatedButton(
 onPressed: _submit,
 child: Text(_isLogin ? 'Login' : 'Sign Up'),
 ),
 TextButton(
 onPressed: () => setState(() => _isLogin = !_isLogin),
 child: Text(_isLogin ? 'Create Account' : 'Back to Login'),
 ),
 ],
 ),
 ),
 );
 }
}