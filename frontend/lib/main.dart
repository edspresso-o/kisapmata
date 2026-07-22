// File: lib/main.dart
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart'; // --- NEW: Import dotenv ---
import 'screens/login_screen.dart';

Future<void> main() async {
  // --- NEW: Required when doing async operations before runApp ---
  WidgetsFlutterBinding.ensureInitialized();
  
  // --- NEW: Load the hidden environment variables ---
  await dotenv.load(fileName: ".env"); 
  
  runApp(const KisapmataApp());
}

class KisapmataApp extends StatelessWidget {
  const KisapmataApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kisapmata Simulator',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto', 
        scaffoldBackgroundColor: const Color(0xFF0A0F1D),
        primaryColor: const Color(0xFFFCA311),
      ),
      home: const LoginScreen(), 
    );
  }
}