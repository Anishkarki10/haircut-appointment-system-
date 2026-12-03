import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'constants/app_colors.dart';
import 'constants/firebase_mode.dart';
import 'repo/user_repo_impl.dart';
import 'viewmodel/user_view_model.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final FirebaseApp app;
  if (useFirebaseEmulator) {
    // Separate named app and demo project: never send dummy accounts to cloud.
    app = await Firebase.initializeApp(
      name: 'kapaltime-local',
      options: const FirebaseOptions(
        apiKey: 'fake-api-key',
        appId: '1:1234567890:android:1234567890abcdef',
        messagingSenderId: '1234567890',
        projectId: 'demo-kapaltime',
      ),
    );
  } else {
    app = await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  }
  final auth = FirebaseAuth.instanceFor(app: app);
  final db = FirebaseFirestore.instanceFor(app: app);
  if (useFirebaseEmulator) {
    await auth.useAuthEmulator('10.0.2.2', 9099);
    db.settings = const Settings(persistenceEnabled: false);
    db.useFirestoreEmulator('10.0.2.2', 8080);
  }
  runApp(ChangeNotifierProvider(
    create: (_) => UserViewModel(userRepo: UserRepoImpl(auth: auth, db: db)),
    child: const MyApp(),
  ));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'KapalTime',
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Inter',
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary, brightness: Brightness.light),
        appBarTheme: const AppBarThemeData(
          backgroundColor: AppColors.background,
          elevation: 0,
          surfaceTintColor: Colors.transparent,
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
