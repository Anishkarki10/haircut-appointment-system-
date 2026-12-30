// US107: the customer and salon colours follow the app's light or dark theme.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/constants/app_palette.dart';
import 'package:haircut_appointment_booking_system/constants/app_theme.dart';
import 'package:haircut_appointment_booking_system/constants/barber_theme.dart';
import 'package:haircut_appointment_booking_system/constants/app_colors.dart';
import 'package:haircut_appointment_booking_system/widgets/shared/app_theme_scope.dart';

// A const widget that reads BarberColors, like most salon screens do.
class _Swatch extends StatelessWidget {
  const _Swatch();
  @override
  Widget build(BuildContext context) => Text('Salon', style: barberText(14));
}

void main() {
  tearDown(() => BarberColors.dark = false);

  Widget app(ThemeMode mode) => MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        builder: (context, child) => AppThemeScope(child: child!),
        home: const Scaffold(body: _Swatch()),
      );

  Color textColor(WidgetTester tester) => tester.widget<Text>(find.text('Salon')).style!.color!;

  testWidgets('switching the theme redraws salon screens in the new colours', (tester) async {
    await tester.pumpWidget(app(ThemeMode.light));
    expect(BarberColors.dark, isFalse);
    expect(textColor(tester), AppPalette.light.text);

    await tester.pumpWidget(app(ThemeMode.dark));
    await tester.pumpAndSettle();
    expect(BarberColors.dark, isTrue);
    expect(textColor(tester), AppPalette.dark.text);
    expect(BarberColors.surface, AppPalette.dark.surface);
    expect(AppColors.text, AppPalette.dark.text);

    await tester.pumpWidget(app(ThemeMode.light));
    await tester.pumpAndSettle();
    expect(textColor(tester), AppPalette.light.text);
  });

  test('light mode keeps the colours as they were', () {
    expect(AppColors.primary, const Color(0xFF235F46));
    expect(AppColors.background, const Color(0xFFFCFDFB));
    expect(BarberColors.surface, Colors.white);
    expect(BarberColors.green, const Color(0xFF235F46));
    expect(BarberColors.red, const Color(0xFFA33A35));
  });
}
