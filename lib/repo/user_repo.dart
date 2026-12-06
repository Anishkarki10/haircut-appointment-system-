import '../model/user_model.dart';

abstract class UserRepo {
  // Authentication
  Future<String> login(String email, String password);
  Future<String> register(String email, String password);
  Future<String> googleLogin();
  Future<void> sendVerification();
  Future<void> resendVerification(String email, String password);
  Future<void> forgetPassword(String email);
  Future<void> signOut();
  String get currentEmail;
  bool get hasPassword;
  bool get hasGoogle;

  // Firestore
  Future<void> addUser(String id, UserModel model);
  Future<void> editProfile(String id, UserModel model);
  Future<void> deleteUser(String id);
  Future<UserModel?> findUserByID(String id);
  Future<UserModel> getUserByID(String id);
  Future<List<UserModel>> getAllUser();

  // Account settings
  Future<void> changePassword(String id, String currentPassword, String newPassword);
  Future<void> requestEmailChange(String id, String newEmail, String currentPassword);
  Future<void> deleteAccount(String id, String password);
}
