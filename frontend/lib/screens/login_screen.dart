// File: lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController(text: 'ramos.oph@kdf.org.ph');
  final TextEditingController passwordController = TextEditingController(text: '123456');
  bool isLoading = false;

 Future<void> handleLogin() async {
    setState(() => isLoading = true);
    
    String serverUrl = kIsWeb ? 'http://127.0.0.1:5000/login' : 'http://10.0.2.2:5000/login';

    try {
      final response = await http.post(
        Uri.parse(serverUrl),
        headers: {"Content-Type": "application/json"},
        body: json.encode({
          "email": emailController.text.trim(),
          "security_key": passwordController.text.trim(),
        }),
      );

      if (response.statusCode == 200) {
        // 1. Decode the JSON from Python
        var responseData = json.decode(response.body);
        
        // 2. Extract the doctor_name from the database
        String loggedInName = responseData['doctor_name'];

        if (mounted) {
          // 3. Pass the name into the Dashboard!
          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(
              builder: (context) => DashboardScreen(doctorName: loggedInName)
            )
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invalid credentials. Access denied.'), backgroundColor: Colors.red));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Server Error: $e'), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF14213D),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), border: Border.all(color: Colors.white.withValues(alpha: 0.1)), borderRadius: BorderRadius.circular(16)), child: const Icon(Icons.security, size: 40, color: Color(0xFFFCA311))),
              const SizedBox(height: 16),
              const Text('KISAPMATA', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
              const Text('Clinical Security & Triage Gateway', style: TextStyle(fontSize: 12, color: Colors.white70)),
              const SizedBox(height: 40),
              _buildInputLabel('PROFESSIONAL EMAIL'),
              _buildInputField(Icons.email, emailController, false),
              const SizedBox(height: 16),
              _buildInputLabel('SECURITY KEY'),
              _buildInputField(Icons.vpn_key, passwordController, true),
              const Spacer(),
              ElevatedButton(
                onPressed: isLoading ? null : handleLogin,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFCA311), foregroundColor: const Color(0xFF14213D), minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Color(0xFF14213D))) : const Text('Authenticate Session', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 16),
              const Text('PAMPANGA STATE UNIVERSITY © 2026', style: TextStyle(fontSize: 8, color: Colors.white54, letterSpacing: 1.5)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Padding(padding: const EdgeInsets.only(bottom: 6), child: Align(alignment: Alignment.centerLeft, child: Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.2))));
  }

  Widget _buildInputField(IconData icon, TextEditingController controller, bool obscure) {
    return Container(
      decoration: BoxDecoration(color: const Color(0xFF0A0F1D).withValues(alpha: 0.8), border: Border.all(color: const Color(0xFF334155)), borderRadius: BorderRadius.circular(12)),
      child: TextField(controller: controller, obscureText: obscure, style: const TextStyle(color: Colors.white, fontSize: 12, fontFamily: 'monospace'), decoration: InputDecoration(prefixIcon: Icon(icon, color: Colors.white54, size: 16), border: InputBorder.none, contentPadding: const EdgeInsets.symmetric(vertical: 14))),
    );
  }
}