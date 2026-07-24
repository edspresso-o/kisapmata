// File: lib/screens/login_screen.dart
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dashboard_screen.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; 

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Production Ready: Blank text controllers
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  bool isLoading = false;

  Future<void> handleLogin() async {
    setState(() => isLoading = true);
    
    // This grabs the base URL from .env and attaches '/login' to the end of it
    String baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:5000';
    String serverUrl = '$baseUrl/login';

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
        var responseData = json.decode(response.body);
        String loggedInName = responseData['doctor_name'];

        if (mounted) {
          Navigator.pushReplacement(
            context, 
            MaterialPageRoute(
              builder: (context) => DashboardScreen(doctorName: loggedInName)
            )
          );
        }
      } 
      // --- NEW: RATE LIMITER CATCHER ---
      else if (response.statusCode == 429) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Too many login attempts. Please wait 60 seconds.',
                style: TextStyle(color: Color(0xFF14213D), fontWeight: FontWeight.bold),
              ), 
              backgroundColor: Color(0xFFFCA311), // Kisapmata Gold/Orange
              behavior: SnackBarBehavior.floating,
            )
          );
        }
      }
      // ---------------------------------
      else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Invalid credentials. Access denied.'), 
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            )
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Server Error: $e'), 
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          )
        );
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
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12), 
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05), 
                  border: Border.all(color: Colors.white.withValues(alpha: 0.1)), 
                  borderRadius: BorderRadius.circular(16)
                ), 
                child: const Icon(Icons.security, size: 40, color: Color(0xFFFCA311))
              ),
              const SizedBox(height: 16),
              const Text('KISAPMATA', style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: Colors.white, letterSpacing: -1)),
              const Text('Clinical Security & Triage Gateway', style: TextStyle(fontSize: 12, color: Colors.white70)),
              
              Container(
                margin: const EdgeInsets.only(top: 32, bottom: 24),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  border: Border.all(color: const Color(0xFFFCA311).withValues(alpha: 0.4)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Icon(Icons.error, color: Color(0xFFFCA311), size: 16),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Authorized access restricted to registered ophthalmologists & clinical triage personnel.',
                        style: TextStyle(color: Colors.white, fontSize: 11, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),

              _buildInputLabel('PROFESSIONAL EMAIL'),
              _buildInputField(Icons.email, emailController, false, 'Email'),
              const SizedBox(height: 16),
              _buildInputLabel('SECURITY KEY'),
              _buildInputField(Icons.vpn_key, passwordController, true, 'Password'),
              
              const Spacer(),
              
              ElevatedButton(
                onPressed: isLoading ? null : handleLogin,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFCA311), 
                  foregroundColor: const Color(0xFF14213D), 
                  minimumSize: const Size(double.infinity, 50), 
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
                ),
                child: isLoading 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Color(0xFF14213D))) 
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text('Authenticate Session', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        SizedBox(width: 8),
                        Icon(Icons.lock, size: 16),
                      ],
                    ),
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 6), 
      child: Align(
        alignment: Alignment.centerLeft, 
        child: Text(label, style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: Colors.white54, letterSpacing: 1.2))
      )
    );
  }

  Widget _buildInputField(IconData icon, TextEditingController controller, bool obscure, String hint) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1D).withValues(alpha: 0.8), 
        border: Border.all(color: const Color(0xFF334155)), 
        borderRadius: BorderRadius.circular(12)
      ),
      child: TextField(
        controller: controller, 
        obscureText: obscure, 
        style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'), 
        decoration: InputDecoration(
          hintText: hint, 
          hintStyle: const TextStyle(color: Colors.white30, fontSize: 12, fontFamily: 'sans-serif'), 
          prefixIcon: Icon(icon, color: Colors.white54, size: 16), 
          border: InputBorder.none, 
          contentPadding: const EdgeInsets.symmetric(vertical: 16)
        )
      ),
    );
  }
}