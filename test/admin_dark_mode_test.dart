// US107: the admin panel follows the app's light or dark theme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:haircut_appointment_booking_system/constants/admin_colors.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:haircut_appointment_booking_system/constants/app_theme.dart';
import 'package:haircut_appointment_booking_system/viewmodel/theme_view_model.dart';
import 'package:haircut_appointment_booking_system/widgets/admin_header.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/app_theme_scope.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return ((x > y ? x : y) + 0.05) / ((x > y ? y : x) + 0.05);
}

void main() {
  tearDown(() => AppColors.dark = false);

  test('light mode keeps the admin colours as they were', () {
    expect(AdminColors.background, const Color(0xFFFCFDFB));
    expect(AdminColors.surface, Colors.white);
    expect(AdminColors.primary, const Color(0xFF405B8B));
    expect(AdminColors.text, const Color(0xFF17211E));
    expect(AdminColors.danger, const Color(0xFFB34444));
  });

  test('dark mode text is readable on every admin background', () {
    AppColors.dark = true;
    for (final back in [AdminColors.background, AdminColors.surface, AdminColors.chartBackground]) {
      for (final front in [
        AdminColors.text, AdminColors.secondary, AdminColors.primary,
        AdminColors.green, AdminColors.warning, AdminColors.danger,
      ]) {
        expect(contrast(front, back), greaterThanOrEqualTo(4.5), reason: '$front on $back');
      }
    }
    expect(contrast(AdminColors.onPrimary, AdminColors.primary), greaterThanOrEqualTo(4.5));
    expect(contrast(AdminColors.onDanger, AdminColors.danger), greaterThanOrEqualTo(4.5));
    expect(contrast(AdminColors.danger, AdminColors.dangerBackground), greaterThanOrEqualTo(4.5));
    expect(contrast(AdminColors.warning, AdminColors.warningBackground), greaterThanOrEqualTo(4.5));
    expect(contrast(Colors.white, AdminColors.darkBlue), greaterThanOrEqualTo(4.5));
  });

  testWidgets('the header switch turns dark mode on and off, on a small phone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ChangeNotifierProvider(
      create: (_) => ThemeViewModel(),
      child: Consumer<ThemeViewModel>(
        builder: (_, theme, _) => MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: theme.themeMode,
          builder: (_, child) => AppThemeScope(child: child!),
          home: Scaffold(body: SafeArea(child: AdminHeader(onLogout: () {}))),
        ),
      ),
    ));
    await tester.tap(find.byTooltip('Use dark mode'));
    await tester.pumpAndSettle();
    expect(AppColors.dark, isTrue);
    expect(tester.widget<Text>(find.text('KapalTime')).style!.color, AdminColors.green);
    await tester.tap(find.byTooltip('Use light mode'));
    await tester.pumpAndSettle();
    expect(AppColors.dark, isFalse);
    expect(tester.takeException(), isNull);
  });
}
