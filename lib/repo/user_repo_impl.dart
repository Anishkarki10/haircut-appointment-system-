// Used by Customer, barber and admin · Login and Profile.
// Connects authentication to the matching Firestore user record.
// Connects the user repository to Firebase Auth and Firestore.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../model/user_model.dart';
import 'user_repo.dart';

class UserRepoImpl implements UserRepo {
  final FirebaseAuth auth;
  final FirebaseFirestore db;

  UserRepoImpl({FirebaseFirestore? firestore, FirebaseAuth? auth})
      : db = firestore ?? FirebaseFirestore.instance,
        auth = auth ?? FirebaseAuth.instance;

  // All customer documents are stored here.
  late final CollectionReference<Map<String, dynamic>> collection =
  db.collection('users');

  // GoogleSignIn.instance is shared, even if another screen creates a repository.
  static Future<void>? _googleInitialization;

  // Check that the signed-in user matches the ID.
  User getCurrentUser(String id) {
    final user = auth.currentUser;
    if (user == null || user.uid != id) {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    return user;
  }

  @override
  String get currentEmail => auth.currentUser?.email ?? '';
  @override
  bool get hasPassword => auth.currentUser?.providerData
      .any((p) => p.providerId == 'password') ?? false;
  @override
  bool get hasGoogle => auth.currentUser?.providerData
      .any((p) => p.providerId == 'google.com') ?? false;

  // Get the Google account credential.
  Future<AuthCredential> googleCredential({bool useDevice = false}) async {
    // The phone build can supply the web client from google-services.json.
    // Normal Android Studio runs still use the Google Services Gradle plugin.
    const webId = String.fromEnvironment('KAPALTIME_GOOGLE_WEB_ID');
    _googleInitialization ??= GoogleSignIn.instance.initialize(
      serverClientId: defaultTargetPlatform == TargetPlatform.android &&
              webId.isNotEmpty
          ? webId
          : null,
    );
    await _googleInitialization;
    final google = GoogleSignIn.instance;
    // The device flow can reuse an authorized account or open a bottom sheet.
    // Only run it after the customer explicitly chooses this option.
    final GoogleSignInAccount? account;
    if (useDevice) {
      final request = google.attemptLightweightAuthentication(
        reportAllExceptions: true,
      );
      if (request == null) {
        throw FirebaseAuthException(code: 'google-device-unavailable');
      }
      account = await request;
    } else {
      account = await google.authenticate();
    }
    if (account == null) {
      throw FirebaseAuthException(code: 'google-device-no-account');
    }
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw FirebaseAuthException(code: 'google-missing-token');
    }
    return GoogleAuthProvider.credential(idToken: token);
  }

  // Only allow verified users to sign in.
  Future<String> requireVerifiedUser(User? user) async {
    if (user == null) throw FirebaseAuthException(code: 'user-not-found');
    await user.reload();
    final refreshed = getCurrentUser(user.uid);
    // Block normal sign-in until the account verifies its email.
    if (!refreshed.emailVerified) {
      throw FirebaseAuthException(code: 'email-not-verified');
    }
    await refreshed.getIdToken(true);
    return refreshed.uid;
  }

  // Wait for Firebase to restore its own session, then check it online.
  @override
  Future<String?> restoreVerifiedSession() async {
    // Wait for Firebase to restore its saved authentication state.
    final user = await auth.authStateChanges().first;
    if (user == null) return null;
    return requireVerifiedUser(user);
  }

  // Sign in with email and password.
  @override
  Future<String> login(String email, String password) async {
    // Check the email and password with Firebase Auth.
    final result = await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    try {
      return await requireVerifiedUser(result.user);
    } catch (_) {
      await signOut();
      rethrow;
    }
  }

  // Create a Firebase account.
  @override
  Future<String> register(String email, String password) async {
    // Create the authentication account before saving the user profile.
    final result = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = result.user;
    if (user == null) throw FirebaseAuthException(code: 'registration-failed');
    return user.uid;
  }

  // Keep the normal Google button as the first choice on every device.
  @override
  Future<UserModel> googleLogin() => _signInWithGoogle(useDevice: false);

  @override
  Future<UserModel> googleLoginFromDevice() => _signInWithGoogle(useDevice: true);

  // Both Android sign-in options must pass the same Firebase and role checks.
  Future<UserModel> _signInWithGoogle({required bool useDevice}) async {
    final method = useDevice ? 'device' : 'picker';
    var step = method;
    try {
      final credential = await googleCredential(useDevice: useDevice);
      step = 'firebase';
      final result = await auth.signInWithCredential(credential);
      step = 'verification';
      final uid = await requireVerifiedUser(result.user);
      step = 'profile';
      return await googleCustomer(uid);
    } on GoogleSignInException catch (error) {
      // Android can return canceled for a dismissed picker or a setup problem.
      // Only report the SDK code, never the account, raw exception or token.
      debugPrint('Google sign-in: $method/${error.code.name}');
      throw FirebaseAuthException(code: 'google-$method-${error.code.name}');
    } on FirebaseException catch (error) {
      debugPrint('Google sign-in: $step/${error.code}');
      if (step == 'profile' && error.code == 'permission-denied') {
        throw FirebaseAuthException(code: 'google-profile-denied');
      }
      rethrow;
    } catch (error) {
      debugPrint('Google sign-in: $step/${error.runtimeType}');
      rethrow;
    }
  }

  // Reuse the verified account. A retry after an interrupted setup also lands here.
  Future<UserModel> googleCustomer(String uid) async {
    final user = getCurrentUser(uid);
    final email = user.email;
    if (!user.emailVerified || email == null || email.isEmpty) {
      throw FirebaseAuthException(code: 'email-not-verified');
    }

    final ref = collection.doc(uid);
    // If two phones sign in together, Firestore retries before replacing any data.
    return db.runTransaction<UserModel>((transaction) async {
      final data = (await transaction.get(ref)).data();
      if (data != null) {
        final saved = UserModel.fromMap(data);
        if (saved.role != 'customer') {
          throw Exception('wrong-role-${saved.role}');
        }
        if (saved.email != email) {
          transaction.update(ref, {'email': email});
          saved.email = email;
        }
        return saved;
      }

      // Firestore requires both names and bookings allow 60 characters in total.
      // Keep a single Google name and use an editable label for a missing surname.
      final words = (user.displayName ?? '').trim().split(RegExp(r'\s+'));
      var first = words.first;
      var last = words.length > 1 ? words.skip(1).join(' ') : 'Customer';
      if (first.isEmpty || '$first $last'.length > 60) {
        first = 'KapalTime';
        last = 'Customer';
      }

      // Edit Profile can fill in the phone and address later.
      final customer = UserModel(
        id: uid,
        firstName: first,
        lastName: last,
        contact: '',
        email: email,
        address: '',
        role: 'customer',
      );
      transaction.set(ref, customer.toMap());
      return customer;
    });
  }

  // Send the verification email.
  @override
  Future<void> sendVerification() async {
    final user = auth.currentUser;
    if (user == null) throw FirebaseAuthException(code: 'requires-recent-login');
    if (!user.emailVerified) await user.sendEmailVerification();
  }

  // Sign in briefly to resend verification.
  @override
  Future<void> resendVerification(String email, String password) async {
    final result = await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    try {
      final user = result.user!;
      await user.reload();
      if (getCurrentUser(user.uid).emailVerified) {
        throw FirebaseAuthException(code: 'email-already-verified');
      }
      await sendVerification();
    } finally {
      await signOut();
    }
  }

  // Send the reset link.
  @override
  Future<void> forgetPassword(String email) => auth.sendPasswordResetEmail(email: email);

  // Sign out of Firebase and Google.
  @override
  Future<void> signOut() async {
    await auth.signOut();
    if (_googleInitialization != null) {
      try {
        await _googleInitialization;
        await GoogleSignIn.instance.signOut();
      } catch (e) {
        debugPrint('Google account picker sign-out failed.');
      }
    }
  }

  // Use the authenticated ID and email before saving.
  void prepareModel(String id, UserModel model) {
    final user = getCurrentUser(id);
    // Check the size of the older byte-based profile photo before writing it.
    if (model.profilePhoto != null &&
        model.profilePhoto!.lengthInBytes > 384 * 1024) {
      throw Exception('photo-too-large');
    }
    model.id = id;
    model.email = user.email ?? '';
  }

  // Save a new customer document.
  @override
  Future<void> addUser(String id, UserModel model) async {
    prepareModel(id, model);
    await collection.doc(id).set(model.toMap());
  }

  // Update the existing customer document.
  @override
  Future<void> editProfile(String id, UserModel model) async {
    prepareModel(id, model);
    await collection.doc(id).update({
      ...model.toMap(),
      // Back to standard times: remove the old ones too.
      if (model.durations.isEmpty) 'durations': FieldValue.delete(),
    });
  }

  // Remove the customer document.
  @override
  Future<void> deleteUser(String id) async {
    getCurrentUser(id);
    await collection.doc(id).delete();
  }

  // Read the latest profile and sync the email if needed.
  @override
  Future<UserModel?> findUserByID(String id) async {
    // Read the current user profile from Firestore.
    final doc = await collection.doc(id).get(
        const GetOptions(source: Source.server)
    );
    final data = doc.data();
    if (data == null) return null;
    // Convert the Firestore fields using UserModel from user_model.dart.
    final model = UserModel.fromMap(data);
    final user = auth.currentUser;
    if (user != null &&
        user.uid == id &&
        user.email != null &&
        model.email != user.email) {
      model.email = user.email!;
      await collection.doc(id).update({'email': model.email});
    }
    return model;
  }

  // Return a user or report a missing profile.
  @override
  Future<UserModel> getUserByID(String id) async {
    final model = await findUserByID(id);
    if (model == null) throw Exception('unable to fetch');
    return model;
  }

  // Convert the documents to user models.
  @override
  Future<List<UserModel>> getAllUser() async {
    final data = await collection.get();
    final allUsers = <UserModel>[];
    for (int i = 0; i < data.docs.length; i++) {
      allUsers.add(UserModel.fromMap(data.docs[i].data()));
    }
    return allUsers;
  }

  // An admin either has the 'admin' claim or a doc in the admins collection.
  @override
  Future<bool> isAdmin(String id) async {
    final user = getCurrentUser(id);
    // Refresh the Firebase token before checking the admin claim.
    final token = await user.getIdTokenResult(true);
    if (token.claims?['admin'] == true) return true;
    final doc = await db.collection('admins').doc(id).get(
        const GetOptions(source: Source.server)
    );
    return doc.exists;
  }

  // Barbers who signed up and are still waiting for a decision.
  @override
  Future<List<UserModel>> getPendingBarbers() async {
    final data = await collection
        .where('role', isEqualTo: 'barber')
        .where('approvalStatus', isEqualTo: UserModel.pendingStatus)
        .get(const GetOptions(source: Source.server));
    return [for (final doc in data.docs) UserModel.fromMap(doc.data())];
  }

  // Only the status and reason change, the rest of the barber's profile
  // stays as it is. firestore.rules refuses a rejection without a reason.
  @override
  Future<void> setApprovalStatus(String id, String status, {String reason = ''}) async {
    if (status != UserModel.approvedStatus && status != UserModel.rejectedStatus) {
      throw Exception('invalid-approval-status');
    }
    final text = reason.trim();
    if (status == UserModel.rejectedStatus) {
      if (text.isEmpty) throw Exception('rejection-reason-required');
      if (text.length > UserModel.maxRejectionReason) throw Exception('rejection-reason-too-long');
    }
    await collection.doc(id).update({
      'approvalStatus': status,
      'rejectionReason': status == UserModel.rejectedStatus ? text : FieldValue.delete(),
    });
  }

  // Confirm the current password before account changes.
  Future<User> verifyPassword(String id, String password) async {
    final user = getCurrentUser(id);
    if (!hasPassword || user.email == null) {
      throw FirebaseAuthException(code: 'password-provider-required');
    }
    final credential = EmailAuthProvider.credential(
        email: user.email!,
        password: password
    );
    await user.reauthenticateWithCredential(credential);
    return getCurrentUser(id);
  }

  // Verify the password before updating it.
  @override
  Future<void> changePassword(String id, String currentPassword, String newPassword) async {
    final user = await verifyPassword(id, currentPassword);
    await user.updatePassword(newPassword);
  }

  // Send verification to the new email.
  @override
  Future<void> requestEmailChange(String id, String newEmail, String currentPassword) async {
    if (hasGoogle) throw FirebaseAuthException(code: 'google-email-managed');
    final user = await verifyPassword(id, currentPassword);
    await user.verifyBeforeUpdateEmail(newEmail);
  }

  // Remove the profile and authentication account.
  @override
  Future<void> deleteAccount(String id, String password) async {
    User user = getCurrentUser(id);
    if (hasPassword) {
      user = await verifyPassword(id, password);
    } else if (hasGoogle) {
      final credential = await googleCredential();
      await user.reauthenticateWithCredential(credential);
      user = getCurrentUser(id);
    } else {
      throw FirebaseAuthException(code: 'requires-recent-login');
    }
    // A new unverified account may not have a profile yet.
    final old = user.emailVerified
        ? (await collection.doc(id).get(const GetOptions(source: Source.server))).data()
        : null;
    await collection.doc(id).delete();
    try {
      await user.delete();
    } catch (_) {
      if (old != null) {
        try {
          await collection.doc(id).set(old);
        } catch (_) {
          throw Exception('Account deletion failed and profile could not be restored');
        }
      }
      rethrow;
    }
    // Clear the Google session after deletion.
    if (_googleInitialization != null) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
  }
}