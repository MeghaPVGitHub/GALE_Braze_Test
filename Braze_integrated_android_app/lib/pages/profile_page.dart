import 'package:flutter/material.dart';
import '../main.dart';

class ProfilePage extends StatefulWidget {
 final String email;
 const ProfilePage({super.key, required this.email});

 @override
 State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
 late TextEditingController _firstName;
 late TextEditingController _lastName;
 late TextEditingController _email;
 late TextEditingController _phone;
 bool _isSaving = false;

 @override
 void initState() {
 super.initState();
 _firstName = TextEditingController();
 _lastName = TextEditingController();
 _email = TextEditingController(text: widget.email);
 _phone = TextEditingController();
 }

 @override
 void dispose() {
 _firstName.dispose();
 _lastName.dispose();
 _email.dispose();
 _phone.dispose();
 super.dispose();
 }

 void _updateProfile() async {
 if (_firstName.text.isEmpty || _lastName.text.isEmpty) return;
 setState(() => _isSaving = true);
 braze.setFirstName(_firstName.text);
 braze.setLastName(_lastName.text);
 braze.setEmail(_email.text);
 braze.setPhoneNumber('+91${_phone.text}');
 await Future.delayed(const Duration(seconds: 1));
 setState(() => _isSaving = false);
 ScaffoldMessenger.of(context).showSnackBar(
 const SnackBar(content: Text('Profile updated ✅')),
 );
 }

 @override
 Widget build(BuildContext context) {
 return Padding(
 padding: const EdgeInsets.all(24),
 child: Column(children: [
 const CircleAvatar(
 radius: 40,
 child: Icon(Icons.person, size: 40),
 ),
 const SizedBox(height: 20),
 TextField(controller: _firstName,
 decoration: const InputDecoration(labelText: 'First Name')),
 const SizedBox(height: 10),
 TextField(controller: _lastName,
 decoration: const InputDecoration(labelText: 'Last Name')),
 const SizedBox(height: 10),
 TextField(controller: _email,
 decoration: const InputDecoration(labelText: 'Email')),
 const SizedBox(height: 10),
 TextField(controller: _phone,
 decoration: const InputDecoration(labelText: 'Phone')),
 const SizedBox(height: 20),
 ElevatedButton(
 onPressed: _isSaving ? null : _updateProfile,
 child: _isSaving
 ? const CircularProgressIndicator()
 : const Text('Update Profile'),
 ),
 ]),
 );
 }
}