import 'package:flutter/material.dart';
import 'package:flutter_application_1/main.dart';
import 'main_navigation.dart';

class LoginScreen extends StatefulWidget {
 const LoginScreen({super.key});

 @override
 State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
 final _formKey = GlobalKey<FormState>();
 final TextEditingController _emailController = TextEditingController();
 final TextEditingController _passwordController = TextEditingController();

 bool _obscurePassword = true;

 @override
 void dispose() {
 _emailController.dispose();
 _passwordController.dispose();
 super.dispose();
 }

 void _login() {
  if (_formKey.currentState!.validate()) {
    final email = _emailController.text.trim();
    
    // Set the user ID in Braze
    braze.changeUser(email); 

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => MainNavigation(userEmail: email),
      ),
    );
  }
}

 @override
 Widget build(BuildContext context) {
 return Scaffold(
 body: SafeArea(
 child: Padding(
 padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
 child: Column(
 children: [
 const Spacer(),
 Container(
 padding: const EdgeInsets.all(18),
 decoration: BoxDecoration(
 color: Colors.indigo.shade50,
 borderRadius: BorderRadius.circular(22),
 ),
 child: Icon(
 Icons.flutter_dash,
 color: Colors.indigo.shade700,
 size: 42,
 ),
 ),
 const SizedBox(height: 20),
 const Text(
 'Welcome back',
 style: TextStyle(
 fontSize: 28,
 fontWeight: FontWeight.w700,
 ),
 ),
 const SizedBox(height: 8),
 Text(
 'Sign in to continue to your demo app',
 style: TextStyle(
 fontSize: 15,
 color: Colors.grey.shade600,
 ),
 ),
 const SizedBox(height: 32),
 Form(
 key: _formKey,
 child: Column(
 children: [
 TextFormField(
 controller: _emailController,
 keyboardType: TextInputType.emailAddress,
 decoration: const InputDecoration(
 labelText: 'Email',
 prefixIcon: Icon(Icons.email_outlined),
 ),
 validator: (value) {
 final email = value?.trim() ?? '';
 if (email.isEmpty) {
 return 'Email is required';
 }
 if (!email.contains('@') || !email.contains('.')) {
 return 'Enter a valid email';
 }
 return null;
 },
 ),
 const SizedBox(height: 16),
 TextFormField(
 controller: _passwordController,
 obscureText: _obscurePassword,
 decoration: InputDecoration(
 labelText: 'Password',
 prefixIcon: const Icon(Icons.lock_outline),
 suffixIcon: IconButton(
 onPressed: () {
 setState(() {
 _obscurePassword = !_obscurePassword;
 });
 },
 icon: Icon(
 _obscurePassword
 ? Icons.visibility_off_outlined
 : Icons.visibility_outlined,
 ),
 ),
 ),
 validator: (value) {
 final password = value?.trim() ?? '';
 if (password.isEmpty) {
 return 'Password is required';
 }
 if (password.length < 6) {
 return 'Password must be at least 6 characters';
 }
 return null;
 },
 ),
 ],
 ),
 ),
 const SizedBox(height: 22),
 SizedBox(
 width: double.infinity,
 height: 54,
 child: ElevatedButton(
 onPressed: _login,
 style: ElevatedButton.styleFrom(
 backgroundColor: Colors.indigo,
 foregroundColor: Colors.white,
 shape: RoundedRectangleBorder(
 borderRadius: BorderRadius.circular(16),
 ),
 ),
 child: const Text(
 'Login',
 style: TextStyle(
 fontSize: 16,
 fontWeight: FontWeight.w600,
 ),
 ),
 ),
 ),
 const SizedBox(height: 12),
 Text(
 'Use any valid email and a password with 6+ characters',
 textAlign: TextAlign.center,
 style: TextStyle(
 color: Colors.grey.shade600,
 fontSize: 13,
 ),
 ),
 const Spacer(),
 ],
 ),
 ),
 ),
 );
 }
}