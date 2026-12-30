// Tests the user repo behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/model/user_model.dart';
import 'package:haircut_appointment_booking_system/repo/user_repo_impl.dart';

void main() {
  late FakeFirebaseFirestore fakeFirestore;
  late UserRepoImpl repo;
  late UserModel customer;

  // Prepare the test data before running the checks.
  setUp(() {
    fakeFirestore = FakeFirebaseFirestore();
    final user = MockUser(
      uid: 'c1',
      email: 'customer@example.com',
      isEmailVerified: true,
    );
    final auth = MockFirebaseAuth(signedIn: true, mockUser: user);
    repo = UserRepoImpl(firestore: fakeFirestore, auth: auth);
    customer = UserModel(
      id: 'c1',
      firstName: 'Bikrant',
      lastName: 'Basnet',
      contact: '+9779800000000',
      email: 'customer@example.com',
    );
  });

  test('addUser saves the customer', () async {
    await repo.addUser('c1', customer);

    final saved = await fakeFirestore.collection('users').doc('c1').get();
    // Check the result against what this test expects.
    expect(saved.exists, isTrue);
    expect(saved['firstName'], 'Bikrant');
    expect(saved['role'], 'customer');
  });

  test('US83: a salon keeps its sign up date when it edits its profile', () async {
    customer.role = 'barber';
    customer.shopName = 'Fade Lab';
    await repo.addUser('c1', customer);
    final applied = (await repo.getUserByID('c1')).appliedAt;
    expect(applied, isNotNull);

    customer.title = 'Owner';
    await repo.editProfile('c1', customer);
    final saved = await repo.getUserByID('c1');
    expect(saved.title, 'Owner');
    expect(saved.appliedAt, applied);
  });

  test('US83: customers have no sign up date', () async {
    await repo.addUser('c1', customer);
    final saved = await fakeFirestore.collection('users').doc('c1').get();
    expect(saved.data()!.containsKey('appliedAt'), isFalse);
  });

  test('getUserByID returns the saved customer', () async {
    await repo.addUser('c1', customer);

    final result = await repo.getUserByID('c1');

    expect(result.id, 'c1');
    expect(result.email, 'customer@example.com');
  });

  test('findUserByID returns null for a missing customer', () async {
    final result = await repo.findUserByID('missing');

    expect(result, isNull);
  });

  test('editProfile updates the address', () async {
    await repo.addUser('c1', customer);
    customer.address = 'Kathmandu';

    await repo.editProfile('c1', customer);

    final result = await repo.getUserByID('c1');
    expect(result.address, 'Kathmandu');
  });

  test('editProfile stores the Cloudinary URL and reads it back', () async {
    const url = 'https://res.cloudinary.com/ikehquoc/image/upload/avatar.jpg';
    await repo.addUser('c1', customer);
    customer.profilePhotoUrl = url;

    await repo.editProfile('c1', customer);

    final saved = await fakeFirestore.collection('users').doc('c1').get();
    expect(saved['profilePhoto'], url);
    final result = await repo.getUserByID('c1');
    expect(result.profilePhotoUrl, url);
    expect(result.profilePhoto, isNull);
  });

  test('deleteUser removes the profile document', () async {
    await repo.addUser('c1', customer);

    await repo.deleteUser('c1');

    final saved = await fakeFirestore.collection('users').doc('c1').get();
    expect(saved.exists, isFalse);
  });
}