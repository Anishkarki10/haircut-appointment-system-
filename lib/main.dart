import 'constants/app_theme.dart';
import 'utils/shared/app_preferences.dart';
import 'viewmodel/theme_view_model.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';

import 'utils/customer/notifications/customer_notification_service.dart';
import 'firebase_options.dart';

import 'repo/admin_repo.dart';
import 'repo/admin_repo_impl.dart';
import 'repo/barber_booking_repo.dart';
import 'repo/barber_booking_repo_impl.dart';
import 'repo/customer_image_repo.dart';
import 'repo/customer_image_repo_impl.dart';
import 'repo/schedule_repo.dart';
import 'repo/schedule_repo_impl.dart';
import 'repo/shop_repo.dart';
import 'repo/shop_repo_impl.dart';
import 'repo/user_repo.dart';
import 'repo/user_repo_impl.dart';
import 'viewmodel/admin_bookings_view_model.dart';
import 'viewmodel/admin_conflicts_view_model.dart';
import 'viewmodel/admin_dashboard_view_model.dart';
import 'viewmodel/admin_recent_bookings_view_model.dart';
import 'viewmodel/admin_reports_view_model.dart';
import 'viewmodel/barber_alerts_view_model.dart';
import 'viewmodel/barber_booking_view_model.dart';
import 'viewmodel/customer_image_view_model.dart';
import 'viewmodel/registration_review_view_model.dart';
import 'viewmodel/schedule_view_model.dart';
import 'viewmodel/shop_view_model.dart';
import 'viewmodel/user_view_model.dart';
import 'screens/authentication/splash_screen.dart';
import 'widgets/shared/app_theme_scope.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Initialize local notifications
  try {
    await NotificationService.initialize();
  } catch (error) {
    debugPrint('Notification setup: $error');
  }

  // US107: Restore the saved theme before opening the app.
  bool darkMode = false;

  try {
    darkMode = await AppPreferences.getDarkMode();
  } catch (_) {
    debugPrint('Unable to load theme preference.');
  }

  runApp(MyApp(darkMode: darkMode));
}

class MyApp extends StatelessWidget {
  final bool darkMode;

  const MyApp({super.key, this.darkMode = false});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeViewModel>(
          create: (_) => ThemeViewModel(darkMode: darkMode),
        ),
        Provider<ImageRepo>(create: (_) => ImageRepoImpl()),
        ChangeNotifierProvider<ImageViewModel>(
          create: (context) =>
              ImageViewModel(imageRepo: context.read<ImageRepo>()),
        ),
        Provider<UserRepo>(create: (_) => UserRepoImpl()),

        ChangeNotifierProvider<UserViewModel>(
          create: (context) =>
              UserViewModel(userRepo: context.read<UserRepo>()),
        ),
        ChangeNotifierProvider<RegistrationReviewViewModel>(
          create: (context) =>
              RegistrationReviewViewModel(userRepo: context.read<UserRepo>()),
        ),
        // Admin panel figures across every salon.
        Provider<AdminRepo>(create: (_) => AdminRepoImpl()),
        ChangeNotifierProvider<AdminDashboardViewModel>(
          create: (context) =>
              AdminDashboardViewModel(adminRepo: context.read<AdminRepo>()),
        ),
        ChangeNotifierProvider<AdminBookingsViewModel>(
          create: (context) =>
              AdminBookingsViewModel(adminRepo: context.read<AdminRepo>()),
        ),
        // US #87: the newest bookings across every salon.
        ChangeNotifierProvider<AdminRecentBookingsViewModel>(
          create: (context) =>
              AdminRecentBookingsViewModel(adminRepo: context.read<AdminRepo>()),
        ),
        // US106: problems customers reported.
        ChangeNotifierProvider<AdminReportsViewModel>(
          create: (context) =>
              AdminReportsViewModel(adminRepo: context.read<AdminRepo>()),
        ),
        // US #44: overlapping bookings and schedule clashes.
        ChangeNotifierProvider<AdminConflictsViewModel>(
          create: (context) =>
              AdminConflictsViewModel(adminRepo: context.read<AdminRepo>()),
        ),
        Provider<ShopRepo>(create: (_) => ShopRepoImpl()),
        ChangeNotifierProvider<ShopViewModel>(
          create: (context) =>
              ShopViewModel(shopRepo: context.read<ShopRepo>()),
        ),
        // Barber working hours, breaks and days off (Hours tab).
        Provider<ScheduleRepo>(create: (_) => ScheduleRepoImpl()),
        ChangeNotifierProvider<ScheduleViewModel>(
          create: (context) =>
              ScheduleViewModel(scheduleRepo: context.read<ScheduleRepo>()),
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

      child: Consumer<ThemeViewModel>(
        builder: (context, themeViewModel, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'KapalTime',

          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeViewModel.themeMode,
          // US107: customer and salon screens follow the theme too.
          builder: (context, child) => AppThemeScope(child: child!),

          home: const SplashScreen(),
        ),
      ),
    );
  }
}
