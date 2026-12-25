
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'utils/customer/notifications/customer_notification_service.dart';
import 'firebase_options.dart';
import 'constants/shared/app_colors.dart';
import 'repo/admin_repo.dart';
import 'repo/admin_repo_impl.dart';
import 'repo/barber_booking_repo.dart';
import 'repo/barber_booking_repo_impl.dart';
import 'repo/customer/customer_image_repo.dart';
import 'repo/customer/customer_image_repo_impl.dart';
import 'repo/schedule_repo.dart';
import 'repo/schedule_repo_impl.dart';
import 'repo/shared/shop_repo.dart';
import 'repo/shared/shop_repo_impl.dart';
import 'repo/shared/user_repo.dart';
import 'repo/shared/user_repo_impl.dart';
import 'viewmodel/admin_bookings_view_model.dart';
import 'viewmodel/admin_conflicts_view_model.dart';
import 'viewmodel/admin_dashboard_view_model.dart';
import 'viewmodel/barber_alerts_view_model.dart';
import 'viewmodel/barber_booking_view_model.dart';
import 'viewmodel/customer/customer_image_view_model.dart';
import 'viewmodel/registration_review_view_model.dart';
import 'viewmodel/schedule_view_model.dart';
import 'viewmodel/shared/shop_view_model.dart';
import 'viewmodel/shared/user_view_model.dart';
import 'screens/authentication/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize local notifications
  try {
    await NotificationService.initialize();
  } catch (error) {
    debugPrint('Notification setup: $error');
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<ImageRepo>(create: (_) => ImageRepoImpl()),
        ChangeNotifierProvider<ImageViewModel>(
          create: (context) => ImageViewModel(
            imageRepo: context.read<ImageRepo>(),
          ),
        ),
        Provider<UserRepo>(
          create: (_) => UserRepoImpl(),
        ),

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
        // Admin panel figures across every salon.
        Provider<AdminRepo>(create: (_) => AdminRepoImpl()),
        ChangeNotifierProvider<AdminDashboardViewModel>(
          create: (context) => AdminDashboardViewModel(
            adminRepo: context.read<AdminRepo>(),
          ),
        ),
        ChangeNotifierProvider<AdminBookingsViewModel>(
          create: (context) => AdminBookingsViewModel(
            adminRepo: context.read<AdminRepo>(),
          ),
        ),
        // US #44: overlapping bookings and schedule clashes.
        ChangeNotifierProvider<AdminConflictsViewModel>(
          create: (context) => AdminConflictsViewModel(
            adminRepo: context.read<AdminRepo>(),
          ),
        ),
        Provider<ShopRepo>(create: (_) => ShopRepoImpl()),
        ChangeNotifierProvider<ShopViewModel>(
          create: (context) => ShopViewModel(
            shopRepo: context.read<ShopRepo>(),
          ),
        ),
        // Barber working hours, breaks and days off (Hours tab).
        Provider<ScheduleRepo>(create: (_) => ScheduleRepoImpl()),
        ChangeNotifierProvider<ScheduleViewModel>(
          create: (context) => ScheduleViewModel(
            scheduleRepo: context.read<ScheduleRepo>(),
          ),
        ),
        // The salon's bookings for the Today tab.
        Provider<BarberBookingRepo>(create: (_) => BarberBookingRepoImpl()),
        ChangeNotifierProvider<BarberBookingViewModel>(
          create: (context) => BarberBookingViewModel(
            bookingRepo: context.read<BarberBookingRepo>(),
          ),
        ),
        // US36: live booking alerts for the salon.
        ChangeNotifierProvider<BarberAlertsViewModel>(
          create: (context) => BarberAlertsViewModel(
            bookingRepo: context.read<BarberBookingRepo>(),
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