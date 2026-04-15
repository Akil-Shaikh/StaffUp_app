import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_config.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  // LOGIN
  Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      // 1. Authenticate with Firebase
      await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/signin'),
        headers: await ApiConfig.getHeaders(),
      );

      final data = ApiConfig.processResponse(response);
      
      // Store local user role if available
      if (data['user'] != null && data['user']['role'] != null) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('role', data['user']['role']);
      }

      return data;
    } on FirebaseAuthException catch (e) {
      // Format Firebase errors nicely for the UI
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        throw Exception('Invalid email or password');
      }
      throw Exception(e.message ?? 'Authentication failed');
    }
  }

  Future<void> logout() async {
    await _firebaseAuth.signOut();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('role');
  }

  // REGISTER
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    required String name,
    required String role,
    String? company,
    String? experience,
    String? resumePath,
    List<String>? preferredJobTypes,
    String? adminSecret,
  }) async {
    // 0. Pre-verify Admin Secret if needed
    if (role == 'admin') {
      try {
        final verifyUri = Uri.parse('${ApiConfig.baseUrl}/auth/verify-admin-secret');
        final verifyRes = await http.post(
          verifyUri,
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({'role': 'admin', 'adminSecret': adminSecret}),
        );
        if (verifyRes.statusCode != 200) {
          final errBody = jsonDecode(verifyRes.body);
          throw Exception(errBody['msg'] ?? 'Invalid Admin Secret');
        }
      } catch (e) {
        rethrow;
      }
    }

    UserCredential? userCredential;
    try {
      // 1. Create User in Firebase
      userCredential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      // 2. Register in MongoDB via Node backend
      try {
        final uri = Uri.parse('${ApiConfig.baseUrl}/auth/signup');
        final request = http.MultipartRequest('POST', uri);
        
        final headers = await ApiConfig.getHeaders();
        request.headers.addAll(headers);

        request.fields['name'] = name;
        request.fields['role'] = role;
        
        if (company != null) request.fields['company'] = company;
        if (experience != null) request.fields['experience'] = experience;
        if (adminSecret != null) request.fields['adminSecret'] = adminSecret;

        if (role == 'candidate') {
          if (resumePath == null) throw Exception('Resume is required for candidates');
          request.files.add(await http.MultipartFile.fromPath('resume', resumePath));
          if (preferredJobTypes != null && preferredJobTypes.isNotEmpty) {
            request.fields['preferredJobTypes'] = jsonEncode(preferredJobTypes);
          }
        }

        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);

        final data = ApiConfig.processResponse(response);
        
        // Store local user role if available
        if (data['user'] != null && data['user']['role'] != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('role', data['user']['role']);
        }

        return data;
      } catch (backendError) {
        // ROLLBACK: Backend registration failed, delete the Firebase user
        try {
          await userCredential.user?.delete();
        } catch (_) {}
        rethrow;
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'weak-password') {
        throw Exception('The password provided is too weak.');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('The account already exists for that email.');
      }
      throw Exception(e.message ?? 'Registration failed');
    } catch (e) {
      // Re-throw any other errors (like the backend error)
      rethrow;
    }
  }
}
