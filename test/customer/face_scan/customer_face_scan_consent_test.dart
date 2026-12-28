// US17: Accepting and declining consent return different results before camera access.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/widgets/customer/face_scan/customer_face_scan_consent.dart';

void main() {
  for (final accepted in [true, false]) {
    testWidgets(accepted ? 'accepting allows a scan' : 'declining prevents a scan', (tester) async {
      bool? result;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: const Text('Open consent'),
              onPressed: () async => result = await askFaceScanConsent(context),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open consent'));
      await tester.pumpAndSettle();
      expect(find.text('Your photo, your choice'), findsOneWidget);
      await tester.tap(find.text(accepted ? 'Accept and continue' : 'Decline'));
      await tester.pumpAndSettle();
      expect(result, accepted);
    });
  }
}
