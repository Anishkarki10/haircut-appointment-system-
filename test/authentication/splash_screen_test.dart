// Control the session delay without calling Firebase or using a real account.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haircut_appointment_booking_system/repo/user_repo.dart';
import 'package:haircut_appointment_booking_system/screens/authentication/login_screen.dart';
import 'package:haircut_appointment_booking_system/screens/authentication/splash_screen.dart';
import 'package:haircut_appointment_booking_system/screens/authentication/welcome_walkthrough_screen.dart';
import 'package:haircut_appointment_booking_system/screens/customer/customer_discover_screen.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/authentication/kapal_brand.dart';

class _UnusedRepo implements UserRepo {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Session extends UserViewModel {
  _Session() : super(userRepo: _UnusedRepo());

  final result = Completer<String?>();
  int checks = 0;

  @override
  Future<String?> restoreLogin() {
    checks++;
    return result.future;
  }
}

void main() {
  Future<_Session> openSplash(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final session = _Session();
    await tester.pumpWidget(
      ChangeNotifierProvider<UserViewModel>.value(
        value: session,
        child: const MaterialApp(home: SplashScreen()),
      ),
    );
    await tester.pump();
    return session;
  }

  testWidgets('the logo keeps moving while the session is pending', (tester) async {
    final session = await openSplash(tester);
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump();
    final motion = tester.widget<KapalBrand>(find.byType(KapalBrand)).motion!;
    await tester.pump(const Duration(seconds: 3));
    final before = motion.value;
    await tester.pump(const Duration(milliseconds: 300));
    expect(before, greaterThan(1));
    expect(motion.value, isNot(before));
    expect(session.checks, 1);

    // The walkthrough should appear immediately after the check, mid-cycle.
    session.result.complete(null);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(WelcomeWalkthroughScreen), findsOneWidget);
    await tester.pumpAndSettle();
    final welcome = tester.widget<WelcomeWalkthroughScreen>(
      find.byType(WelcomeWalkthroughScreen),
    );
    expect(welcome.nextScreen, isA<LoginScreen>());
    expect(find.byType(SplashScreen), findsNothing);
  });

  testWidgets('fast customer login keeps Discover as the destination', (tester) async {
    final session = await openSplash(tester);
    session.result.complete('customer');
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pumpAndSettle();
    final welcome = tester.widget<WelcomeWalkthroughScreen>(
      find.byType(WelcomeWalkthroughScreen),
    );
    expect(welcome.nextScreen, isA<CustomerDiscoverScreen>());
    expect(session.checks, 1);
  });

  testWidgets('leaving splash cancels its ticker and pending navigation', (tester) async {
    final session = await openSplash(tester);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(const SizedBox.shrink());
    session.result.complete(null);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.binding.transientCallbackCount, 0);
  });
}
