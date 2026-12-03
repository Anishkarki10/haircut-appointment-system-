import 'package:flutter/foundation.dart';

// Local testing is opt-in and never enabled in a release build.
const useFirebaseEmulator = kDebugMode && bool.fromEnvironment(
  'USE_FIREBASE_EMULATOR', defaultValue: false,
);
