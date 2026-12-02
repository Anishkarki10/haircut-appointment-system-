import '../model/user_model.dart';

abstract class UserRepo {

  // authentication

  Future<String> login(String email, String password);

  Future<String> register(String email, String password);

  Future<void> forgetPassword(String email);

  Future<void> signOut();

  Future<void> changePassword(
      String id,
      String currentPassword,
      String newPassword,
      );

  Future<void> requestEmailChange(
      String id,
      String newEmail,
      String currentPassword,
      );

  Future<void> deleteAccount(
      String id,
      String password,
      );

  // firestore

  Future<void> addUser(String id, UserModel model);

  Future<void> editProfile(String id, UserModel model);

  Future<void> deleteUser(String id);

  Future<UserModel> getUserByID(String id);

  Future<List<UserModel>> getAllUser();

}