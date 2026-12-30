// Customer login. Skip the native account picker and test the real profile logic.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo_impl.dart';
import 'package:haircut_appointment_booking_system/utils/shared/app_preferences.dart';
import 'package:haircut_appointment_booking_system/viewmodel/user_view_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _GoogleRepo extends UserRepoImpl {
  _GoogleRepo(MockFirebaseAuth auth, FakeFirebaseFirestore db)
      : super(auth: auth, firestore: db);

  @override
  Future<UserModel> googleLogin() => googleCustomer('test-customer');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore db;

  UserViewModel signedIn(String name) {
    final user = MockUser(
      uid: 'test-customer',
      displayName: name,
      email: 'first@example.com',
      isEmailVerified: true,
    );
    final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
    return UserViewModel(userRepo: _GoogleRepo(auth, db));
  }

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = FakeFirebaseFirestore();
  });

  test('first Google login creates a customer and remembers the session', () async {
    final vm = signedIn('Asha Maya Rai');
    expect(await vm.googleLogin(), isTrue, reason: vm.error);
    final doc = await db.collection('users').doc('test-customer').get();
    expect(doc['name'], 'Asha Maya Rai');
    expect(doc['role'], 'customer');
    expect(doc['contact'], '');
    expect(doc['address'], '');
    expect(await AppPreferences.getUserId(), 'test-customer');
    expect(await AppPreferences.getRole(), 'customer');
  });

  test('a single name still gives Firestore two nonempty fields', () async {
    final vm = signedIn('Asha');
    expect(await vm.googleLogin(), isTrue, reason: vm.error);
    expect(vm.users!.firstName, 'Asha');
    expect(vm.users!.lastName, 'Customer');
  });

  test('another login preserves edits and creates no duplicate', () async {
    final vm = signedIn('Asha Rai');
    expect(await vm.googleLogin(), isTrue, reason: vm.error);
    final users = db.collection('users');
    await users.doc('test-customer').update({
      'address': 'Kathmandu',
      'contact': '+9779800000000',
    });
    expect(await vm.googleLogin(), isTrue, reason: vm.error);
    expect(vm.users!.address, 'Kathmandu');
    expect(vm.users!.contact, '+9779800000000');
    expect((await users.get()).docs, hasLength(1));
  });

  test('a salon account keeps its role and gets no customer session', () async {
    final vm = signedIn('Asha Rai');
    final ref = db.collection('users').doc('test-customer');
    await ref.set({'id': 'test-customer', 'role': 'barber'});
    expect(await vm.googleLogin(), isFalse);
    expect(vm.error, contains('wrong-role-barber'));
    expect(vm.userId, isNull);
    expect(await AppPreferences.getUserId(), isNull);
    expect((await ref.get())['role'], 'barber');
  });
}
