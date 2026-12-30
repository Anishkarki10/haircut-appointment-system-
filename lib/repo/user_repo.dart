// Used by Customer, barber and admin · Login and Profile.
// Defines sign-in and account requests for the user view model.
// Lists the authentication and user actions needed by UserViewModel.
import '../model/user_model.dart';

abstract class UserRepo {
  // Authentication methods
  Future<String> login(String email, String password);
  // Creates an authentication account and returns its ID.
  Future<String> register(String email, String password);
  // Returns the saved customer after Google sign-in.
  Future<UserModel> googleLogin();
  // Android customers can explicitly try the account already on their phone.
  Future<UserModel> googleLoginFromDevice();
  // Requests a verification email for the current user.
  Future<void> sendVerification();
  // Requests another verification email for the entered account.
  Future<void> resendVerification(String email, String password);
  // Requests a password reset email.
  Future<void> forgetPassword(String email);
  // Ends the current sign-in session.
  Future<void> signOut();
  // Check the existing Firebase session without asking for a password.
  Future<String?> restoreVerifiedSession();

  // Check the current sign-in method.
  String get currentEmail;
  bool get hasPassword;
  bool get hasGoogle;

  // Read and write customer details
  Future<void> addUser(String id, UserModel model);
  // Updates an existing user document.
  Future<void> editProfile(String id, UserModel model);
  // Removes the selected user document.
  Future<void> deleteUser(String id);
  // Reads a user document, returning null when it does not exist.
  Future<UserModel?> findUserByID(String id);
  // Reads the user document using its ID.
  Future<UserModel> getUserByID(String id);
  // Loads the list of user documents.
  Future<List<UserModel>> getAllUser();

  // Admin: review new barber registrations
  Future<bool> isAdmin(String id);
  // Loads barber accounts waiting for approval.
  Future<List<UserModel>> getPendingBarbers();
  // A rejection needs a [reason] for the salon owner; an approval clears it.
  Future<void> setApprovalStatus(String id, String status, {String reason = ''});

  // Account settings and security
  Future<void> changePassword(String id, String currentPassword, String newPassword);
  // Requests verification of the new email before changing the saved email.
  Future<void> requestEmailChange(String id, String newEmail, String currentPassword);
  // Deletes the account after checking its credentials.
  Future<void> deleteAccount(String id, String password);
}
