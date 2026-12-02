import '../model/user_model.dart';
import 'user_repo.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserRepoImpl implements UserRepo {

  final auth = FirebaseAuth.instance;
  final db = FirebaseFirestore.instance;

  late final CollectionReference<Map<String, dynamic>> collection =
  db.collection("users");

  // ---------------- Authentication ----------------

  @override
  Future<String> login(String email, String password) async {
    final user = await auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final userId = user.user?.uid;

    if (userId == null) {
      throw Exception("login failed");
    }

    return userId;
  }

  @override
  Future<String> register(String email, String password) async {
    final user = await auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final userId = user.user?.uid;

    if (userId == null) {
      throw Exception("registration failed");
    }

    return userId;
  }

  @override
  Future<void> forgetPassword(String email) {
    return auth.sendPasswordResetEmail(email: email);
  }

  @override
  Future<void> signOut() {
    return auth.signOut();
  }

  // ---------------- Current User ----------------

  User getCurrentUser(String id) {
    final user = auth.currentUser;

    if (user == null || user.uid != id) {
      throw Exception("Please sign in again");
    }

    return user;
  }

  // ---------------- Password Verification ----------------

  Future<User> verifyPassword(
      String id,
      String password,
      ) async {
    final user = getCurrentUser(id);

    final email = user.email;

    if (email == null) {
      throw Exception("User email not found");
    }

    final credential = EmailAuthProvider.credential(
      email: email,
      password: password,
    );

    await user.reauthenticateWithCredential(credential);

    return user;
  }

  // ---------------- Change Password ----------------

  @override
  Future<void> changePassword(
      String id,
      String currentPassword,
      String newPassword,
      ) async {
    final user = await verifyPassword(
      id,
      currentPassword,
    );

    await user.updatePassword(newPassword);
  }

  // ---------------- Change Email ----------------

  @override
  Future<void> requestEmailChange(
      String id,
      String newEmail,
      String currentPassword,
      ) async {
    final user = await verifyPassword(
      id,
      currentPassword,
    );

    await user.verifyBeforeUpdateEmail(newEmail);
  }

  // ---------------- Profile Photo Validation ----------------

  void validateProfilePhoto(UserModel model) {
    final photo = model.profilePhoto;

    if (photo != null &&
        photo.lengthInBytes > 384 * 1024) {
      throw Exception(
        "Profile photo is too large. "
            "Choose an image smaller than 384 KB.",
      );
    }
  }

  // ---------------- Add User ----------------

  @override
  Future<void> addUser(String id, UserModel model) {
    final user = getCurrentUser(id);

    validateProfilePhoto(model);

    model.id = id;
    model.email = user.email ?? model.email;

    return collection.doc(id).set(model.toMap());
  }

  // ---------------- Edit Profile ----------------

  @override
  Future<void> editProfile(
      String id,
      UserModel model,
      ) {
    final user = getCurrentUser(id);

    validateProfilePhoto(model);

    model.id = id;

    // Email must come from Firebase Authentication.
    model.email = user.email ?? model.email;

    return collection.doc(id).update(model.toMap());
  }

  // ---------------- Delete Firestore User ----------------

  @override
  Future<void> deleteUser(String id) {
    getCurrentUser(id);

    return collection.doc(id).delete();
  }

  // ---------------- Delete Complete Account ----------------

  @override
  Future<void> deleteAccount(
      String id,
      String password,
      ) async {
    final user = await verifyPassword(
      id,
      password,
    );

    final snapshot = await collection.doc(id).get();
    final oldData = snapshot.data();

    await deleteUser(id);

    try {
      await user.delete();
    } catch (e) {

      // Try to restore the profile if account deletion fails.
      if (oldData != null &&
          auth.currentUser?.uid == id) {
        try {
          await collection.doc(id).set(oldData);
        } catch (_) {
          throw Exception(
            "Account deletion failed and the profile "
                "could not be restored. Contact support.",
          );
        }
      }

      rethrow;
    }
  }

  // ---------------- Get User By ID ----------------

  @override
  Future<UserModel> getUserByID(String id) async {
    final data = await collection.doc(id).get();

    final user = data.data();

    if (user != null) {
      final model = UserModel.fromMap(user);

      final currentUser = auth.currentUser;

      // Synchronise the email after a verified email change.
      if (currentUser != null &&
          currentUser.uid == id &&
          currentUser.email != null &&
          currentUser.email != model.email) {

        model.email = currentUser.email!;

        await collection.doc(id).update({
          'email': model.email,
        });
      }

      return model;
    }

    throw Exception("unable to fetch user");
  }

  // ---------------- Get All Users ----------------

  @override
  Future<List<UserModel>> getAllUser() async {
    final data = await collection.get();

    List<UserModel> allUsers = [];

    for (int i = 0; i < data.docs.length; i++) {
      allUsers.add(
        UserModel.fromMap(data.docs[i].data()),
      );
    }

    return allUsers;
  }

}