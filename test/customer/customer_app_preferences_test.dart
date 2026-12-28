// Tests the customer app preferences behaviour and expected results.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_preferences.dart';
import 'package:haircut_appointment_booking_system/model/shared/user_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/shared/user_view_model.dart';
import '../review_registrations_test.dart' show FakeUserRepo, barber;

// Simulate a verified or unverified session without contacting Firebase.
class SessionRepo extends FakeUserRepo {
  bool verified = true;

  // Reloads and verifies the current Firebase Auth session.
  @override
  Future<String?> restoreVerifiedSession() async {
    if (!verified) throw Exception('email-not-verified');
    return signedIn;
  }
}

void main() {
  // Initialise the Flutter test binding before using widgets or plugins.
  TestWidgetsFlutterBinding.ensureInitialized();
  late SessionRepo repo;
  late UserViewModel model;

  // Prepare the test data before running the checks.
  setUp(() {
    // Use mock device preferences so the test does not depend on saved app data.
    SharedPreferences.setMockInitialValues({});
    repo = SessionRepo();
    model = UserViewModel(userRepo: repo);
  });

  test('logout clears login details and keeps favourites separate', () async {
    await AppPreferences.saveLogin('a', 'customer');
    await AppPreferences.saveFavourites('a', ['shop1', 'shop2']);
    await AppPreferences.saveFavourites('b', ['shop3']);
    // Check the result against what this test expects.
    expect(await AppPreferences.getUserId(), 'a');
    expect(await AppPreferences.getRole(), 'customer');

    await AppPreferences.clearLogin();

    expect(await AppPreferences.getUserId(), isNull);
    expect(await AppPreferences.getRole(), isNull);
    expect(await AppPreferences.getFavourites('a'), ['shop1', 'shop2']);
    expect(await AppPreferences.getFavourites('b'), ['shop3']);

    await AppPreferences.saveFavourites('a', ['shop2']);
    expect(await AppPreferences.getFavourites('a'), ['shop2']);
  });

  test('opening the app again restores the signed-in profile', () async {
    repo.users['a'] = UserModel(
      id: 'a',
      firstName: 'Bikrant',
      lastName: 'Basnet',
      email: 'a@test.com',
      contact: '',
    );
    expect(await model.login('a@test.com', 'pw'), isTrue);

    final reopened = UserViewModel(userRepo: repo);
    final role = await reopened.restoreLogin();

    expect(role, 'customer');
    expect(reopened.users?.id, 'a');
    expect(await reopened.signOut(), isTrue);
    expect(await AppPreferences.getUserId(), isNull);
  });

  test('a different Firebase account clears the saved login', () async {
    await AppPreferences.saveLogin('a', 'customer');
    repo.signedIn = 'b';

    final role = await model.restoreLogin();

    expect(role, isNull);
    expect(repo.signedIn, isNull);
    expect(await AppPreferences.getUserId(), isNull);
  });

  test('a saved ID alone cannot restore login', () async {
    await AppPreferences.saveLogin('a', 'customer');

    expect(await model.restoreLogin(), isNull);
  });

  test('an unverified account cannot restore login', () async {
    await AppPreferences.saveLogin('a', 'customer');
    repo.signedIn = 'a';
    repo.verified = false;

    expect(await model.restoreLogin(), isNull);
  });

  test('restoring a barber checks approval again', () async {
    repo.users['b'] = barber('b', 'Test', status: 'approved');
    expect(await model.login('b@test.com', 'pw', role: 'barber'), isTrue);
    final reopened = UserViewModel(userRepo: repo);
    expect(await reopened.restoreLogin(), 'barber');

    repo.users['b'] = barber('b', 'Test', status: 'rejected');

    expect(await reopened.restoreLogin(), isNull);
  });

  test('restoring an admin checks access again', () async {
    repo.admins.add('boss');
    expect(await model.adminLogin('boss@test.com', 'pw'), isTrue);
    final reopened = UserViewModel(userRepo: repo);
    expect(await reopened.restoreLogin(), 'admin');

    repo.admins.clear();

    expect(await reopened.restoreLogin(), isNull);
  });
}