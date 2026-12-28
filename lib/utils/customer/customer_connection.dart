// Recognises network errors so customer screens can show a retry option.
import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

// Identify connection-related failures without extra network requests.
class CustomerConnection {
  static const _codes = {
    'network-request-failed',
    'unavailable',
    'deadline-exceeded',
  };

  // Checks if a failed request was caused by the network.
  static bool isConnectionError(Object? error) {
    if (error == null) return false;
    if (error is SocketException || error is TimeoutException) {
      return true;
    }
    if (error is FirebaseException) {
      return _codes.contains(error.code);
    }

    // Some existing ViewModels store errors as strings.
    final message = error.toString().trim();
    if (message.startsWith('SocketException:') ||
        message.startsWith('TimeoutException:') ||
        message.startsWith('TimeoutException after ')) {
      return true;
    }

    for (final code in _codes) {
      if (message == code ||
          message.startsWith('[cloud_firestore/$code]') ||
          message.startsWith('[firebase_auth/$code]')) {
        return true;
      }
    }

    return false;
  }
}
