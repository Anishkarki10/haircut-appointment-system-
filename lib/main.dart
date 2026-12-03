import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:haircut_appointment_booking_system/screens/splash_screen.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';

import 'constants/app_colors.dart';
import 'repo/user_repo_impl.dart';
import 'viewmodel/user_view_model.dart';
import 'screens/login_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    ChangeNotifierProvider(
      create: (context) => UserViewModel(
        userRepo: UserRepoImpl(),
      ),
      child: const MyApp(),
    ),
  );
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

        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ),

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

