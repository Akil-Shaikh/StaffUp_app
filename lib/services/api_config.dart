import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

class ApiConfig {
  static const String baseUrl = 'http://127.0.0.1:5000/api'; // Use 10.0.2.2 for Android Emulator

  // Dynamically get the Firebase ID token
  static Future<Map<String, String>> getHeaders() async {
    final user = FirebaseAuth.instance.currentUser;
    // forceRefresh: false will use the cached token unless it's expired
    final token = await user?.getIdToken(false); 

    return {
      "Content-Type": "application/json",
      if (token != null) "x-auth-token": token, 
    };
  }

  static dynamic processResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return jsonDecode(response.body);
    } else {
      // Try to extract the backend's clean error message
      String message;
      try {
        final errorBody = jsonDecode(response.body);
        message = errorBody['msg'] ?? 'Server Error';
      } catch (_) {
        message = 'Error ${response.statusCode}';
      }
      throw ApiException(message);
    }
  }
}

/// Clean exception class that shows only the message (no "Exception:" prefix)
class ApiException implements Exception {
  final String message;
  const ApiException(this.message);
  @override
  String toString() => message;
}
