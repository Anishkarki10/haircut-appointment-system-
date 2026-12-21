import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:haircut_appointment_booking_system/utils/customer/customer_app_preferences.dart';
import 'package:haircut_appointment_booking_system/model/customer/customer_user_model.dart';
import 'package:haircut_appointment_booking_system/viewmodel/customer/customer_user_view_model.dart';
import '../review_registrations_test.dart' show FakeUserRepo, barber;

class SessionRepo extends FakeUserRepo {
  bool verified = true;

  @override
  Future<String?> restoreVerifiedSession() async {
    if (!verified) throw Exception('email-not-verified');
    return signedIn;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  UserModel customer(String id) => UserModel(
    id: id, firstName: 'Test', lastName: 'Customer',
    email: '$id@test.com', contact: '',
  );

  test('save login and keep separate favourites on logout', () async {
    await AppPreferences.saveLogin('a', 'customer');
    await AppPreferences.saveFavourites('a', ['shop1', 'shop2']);
    await AppPreferences.saveFavourites('b', ['shop3']);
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

  test('normal login is remembered and restored with profile', () async {
    final repo = SessionRepo()..users['a'] = customer('a');
    final vm = UserViewModel(userRepo: repo);
    expect(await vm.login('a@test.com', 'pw'), isTrue);
    final restored = UserViewModel(userRepo: repo);
    expect(await restored.restoreLogin(), 'customer');
    expect(restored.users?.id, 'a');
    expect(await restored.signOut(), isTrue);
    expect(await AppPreferences.getUserId(), isNull);
  });

  test('saved UID alone cannot open an account', () async {
    await AppPreferences.saveLogin('a', 'customer');
    final repo = SessionRepo()..signedIn = 'b';
    final vm = UserViewModel(userRepo: repo);
    expect(await vm.restoreLogin(), isNull);
    expect(repo.signedIn, isNull);
    expect(await AppPreferences.getUserId(), isNull);
  });

  test('missing Firebase session cannot restore login', () async {
    await AppPreferences.saveLogin('a', 'customer');
    final vm = UserViewModel(userRepo: SessionRepo());
    expect(await vm.restoreLogin(), isNull);
  });

  test('unverified account cannot restore login', () async {
    await AppPreferences.saveLogin('a', 'customer');
    final repo = SessionRepo()
      ..signedIn = 'a'
      ..verified = false;
    expect(await UserViewModel(userRepo: repo).restoreLogin(), isNull);
  });

  test('approval is checked again when restoring a barber', () async {
    final repo = SessionRepo()
      ..users['b'] = barber('b', 'Test', status: 'approved');
    final vm = UserViewModel(userRepo: repo);
    expect(await vm.login('b@test.com', 'pw', role: 'barber'), isTrue);
    expect(await UserViewModel(userRepo: repo).restoreLogin(), 'barber');
    repo.users['b'] = repo.users['b']!.copyWith(approvalStatus: 'rejected');
    expect(await UserViewModel(userRepo: repo).restoreLogin(), isNull);
  });

  test('admin access is checked again when restoring', () async {
    final repo = SessionRepo()..admins.add('boss');
    final vm = UserViewModel(userRepo: repo);
    expect(await vm.adminLogin('boss@test.com', 'pw'), isTrue);
    expect(await UserViewModel(userRepo: repo).restoreLogin(), 'admin');
    repo.admins.clear();
    expect(await UserViewModel(userRepo: repo).restoreLogin(), isNull);
  });
}
