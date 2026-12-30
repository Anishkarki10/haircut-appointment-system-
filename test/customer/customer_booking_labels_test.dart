// Tests the customer booking labels behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/utils/customer/booking/customer_booking_labels.dart';

void main() {
  test('Shows service duration in minutes and hours', () {
    // Check the result against what this test expects.
    expect(durationLabel(30), '30 min');
    expect(durationLabel(60), '1 hr');
    expect(durationLabel(90), '1 hr 30 min');
  });

  test('Shows a range only when service durations differ', () {
    expect(minutesLabel((30, 30)), '30 min');
    expect(minutesLabel((30, 45)), '30 min – 45 min');
  });

  test('Shows booking times in twelve-hour format', () {
    expect(timeLabel(0), '12:00 AM');
    expect(timeLabel(720), '12:00 PM');
    expect(timeLabel(810), '1:30 PM');
  });
}
