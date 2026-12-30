// Customer login and account deletion both use this Google account request.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAccountService {
  static const _channel = MethodChannel('kapaltime/google');
  static Future<void>? _initialization;

  static bool get _android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  // Android uses GoogleAccountPicker.kt. Keep the existing plugin for iOS.
  static Future<AuthCredential> credential() async {
    String? token;
    if (_android) {
      try {
        token = await _channel.invokeMethod<String>('select');
      } on PlatformException catch (error) {
        throw FirebaseAuthException(code: error.code);
      }
    } else {
      final google = GoogleSignIn.instance;
      _initialization ??= google.initialize();
      await _initialization;
      final account = await google.authenticate();
      token = account.authentication.idToken;
    }
    if (token == null || token.isEmpty) {
      throw FirebaseAuthException(code: 'google-missing-token');
    }
    return GoogleAuthProvider.credential(idToken: token);
  }

  // A failed cleanup must not undo a successful Firebase sign-out.
  static Future<void> clear() async {
    try {
      if (_android) {
        await _channel.invokeMethod<void>('clear');
      } else if (_initialization != null) {
        await _initialization;
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      debugPrint('Google sign-in: could not clear account selection.');
    }
  }
}
