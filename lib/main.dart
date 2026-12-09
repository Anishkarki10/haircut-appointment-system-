import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'constants/app_colors.dart';
import 'repo/shop_repo.dart';
import 'repo/shop_repo_impl.dart';
import 'repo/user_repo.dart';
import 'repo/user_repo_impl.dart';
import 'viewmodel/registration_review_view_model.dart';
import 'viewmodel/shop_view_model.dart';
import 'viewmodel/user_view_model.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Connect to the real Firebase project.
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // Use the same theme throughout the app.
  @override
  Widget build(BuildContext context) {
    // Share the repository and ViewModel with the screens.
    return MultiProvider(
      providers: [
        Provider<UserRepo>(create: (_) => UserRepoImpl()),
        ChangeNotifierProvider<UserViewModel>(
          create: (context) => UserViewModel(
            userRepo: context.read<UserRepo>(),
          ),
        ),
        ChangeNotifierProvider<RegistrationReviewViewModel>(
          create: (context) => RegistrationReviewViewModel(
            userRepo: context.read<UserRepo>(),
          ),
        ),
        Provider<ShopRepo>(create: (_) => ShopRepoImpl()),
        ChangeNotifierProvider<ShopViewModel>(
          create: (context) => ShopViewModel(
            shopRepo: context.read<ShopRepo>(),
          ),
        ),
      ],
      child: MaterialApp(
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
      ),
    );
  }
}