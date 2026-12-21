import '../../model/customer/customer_user_model.dart';

abstract class UserRepo {
  // Authentication methods
  Future<String> login(String email, String password);
  Future<String> register(String email, String password);
  Future<String> googleLogin();
  Future<void> sendVerification();
  Future<void> resendVerification(String email, String password);
  Future<void> forgetPassword(String email);
  Future<void> signOut();
  // Check the existing Firebase session without asking for a password.
  Future<String?> restoreVerifiedSession();

  // Check the current sign-in method.
  String get currentEmail;
  bool get hasPassword;
  bool get hasGoogle;

  // Read and write customer details
  Future<void> addUser(String id, UserModel model);
  Future<void> editProfile(String id, UserModel model);
  Future<void> deleteUser(String id);
  Future<UserModel?> findUserByID(String id);
  Future<UserModel> getUserByID(String id);
  Future<List<UserModel>> getAllUser();

  // Admin: review new barber registrations
  Future<bool> isAdmin(String id);
  Future<List<UserModel>> getPendingBarbers();
  // A rejection needs a [reason] for the salon owner; an approval clears it.
  Future<void> setApprovalStatus(String id, String status, {String reason = ''});

  // Account settings and security
  Future<void> changePassword(String id, String currentPassword, String newPassword);
  Future<void> requestEmailChange(String id, String newEmail, String currentPassword);
  Future<void> deleteAccount(String id, String password);
}
