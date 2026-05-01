import 'dart:convert';
import 'package:flutter/foundation.dart'; // Needed for kIsWeb
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class AuthService {
  // The google_sign_in package handles cross-platform abstraction automatically.
  // We only strictly need to provide the clientId for Web deployments.
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId:
        kIsWeb ? 'YOUR_GOOGLE_CLIENT_ID.apps.googleusercontent.com' : null,
    scopes: [
      'email',
      'profile',
    ],
  );

  /// Initiates the platform-specific Google Sign-In flow
  Future<String?> signInAndAuthenticateWithBackend() async {
    try {
      // 1. Authenticate with Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return 'Sign-in aborted by user.';
      }

      // 2. Obtain auth details (specifically the ID token)
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final String? idToken = googleAuth.idToken;

      if (idToken == null) {
        return 'Failed to retrieve ID token from Google.';
      }

      // 3. Send the token to the Dart Frog backend for verification and Postgres storage
      // Use 10.0.2.2 for Android emulators, localhost for Web/iOS simulators.
      final String backendUrl =
          kIsWeb ? 'http://localhost:8080' : 'http://10.0.2.2:8080';

      final response = await http.post(
        Uri.parse('$backendUrl/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'email': googleUser.email,
          'name': googleUser.displayName,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Save data['token'] securely in storage (e.g. flutter_secure_storage)
        return 'Success: Welcome ${data['user']['display_name']}!';
      } else {
        return 'Backend Error: ${response.statusCode} - ${response.body}';
      }
    } catch (error) {
      return 'Sign-in failed: $error';
    }
  }

  Future<void> signOut() async {
    await _googleSignIn.signOut();
  }
}
