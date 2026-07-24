// File: lib/services/auth_service.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AuthService {
  
  // Your generated registration function
  static Future<bool> registerDoctor({
    required String doctorName,
    required String email,
    required String password,
  }) async {
    try {
      String baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://127.0.0.1:5000';

      if (!kIsWeb && baseUrl.contains('127.0.0.1')) {
        baseUrl = baseUrl.replaceAll('127.0.0.1', '10.0.2.2');
      }

      String serverUrl = '$baseUrl/register';
      String secretKey = dotenv.env['API_SECRET_KEY'] ?? 'kisapmata_kdf_2026_secure';

      final response = await http.post(
        Uri.parse(serverUrl),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $secretKey', 
        },
        body: jsonEncode({
          'doctor_name': doctorName,
          'email': email,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 && data['status'] == 'success') {
        print("Registration successful: ${data['message']}");
        return true;
      } else {
        print("Registration failed: ${data['message']}");
        return false;
      }
    } catch (e) {
      print("Error connecting to registration API: $e");
      return false;
    }
  }
}