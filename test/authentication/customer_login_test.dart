// Tests the customer login behaviour and expected results.
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:haircut_appointment_booking_system/repo/shared/user_repo_impl.dart';

void main() {
  late MockFirebaseAuth auth;
  late UserRepoImpl repo;

  const email = 'customer@example.com';
  const password = 'Example123';

  // Prepare the test data before running the checks.
  setUp(() {
    final user = MockUser(uid: 'c1', email: email, isEmailVerified: true);
    auth = MockFirebaseAuth(mockUser: user);
    repo = UserRepoImpl(firestore: FakeFirebaseFirestore(), auth: auth);
  });

  test('login returns the verified customer ID as a String', () async {
    final result = await repo.login(email, password);

    // Check the result against what this test expects.
    expect(result.runtimeType, String);
    expect(result, 'c1');
    expect(auth.currentUser?.uid, 'c1');
  });

  test('login rejects an unverified customer and signs them out', () async {
    final user = MockUser(uid: 'c2', email: email, isEmailVerified: false);
    auth = MockFirebaseAuth(mockUser: user);
    repo = UserRepoImpl(firestore: FakeFirebaseFirestore(), auth: auth);

    await expectLater(
      repo.login(email, password),
      throwsA(isA<FirebaseAuthException>().having(
            (error) => error.code,
        'code',
        'email-not-verified',
      )),
    );

    expect(auth.currentUser, isNull);
  });

  test('resending for a verified email closes the temporary login', () async {
    await expectLater(
      repo.resendVerification(email, password),
      throwsA(isA<FirebaseAuthException>().having(
            (error) => error.code, 'code', 'email-already-verified',
      )),
    );
    expect(auth.currentUser, isNull);
  });

  test('signOut clears the signed-in customer', () async {
    await repo.login(email, password);

    await repo.signOut();

    expect(auth.currentUser, isNull);
  });
}